import Foundation
import DudevShared

final class EventRouter: @unchecked Sendable {
    private let onStatusChange: @Sendable (AgentStatus) -> Void
    private let machineName: String

    private var currentStatus: StatusType = .idle
    private var currentSessionID: String = ""
    private var lastEventTime: Date = .now

    private var waitingTimer: DispatchSourceTimer?
    private var idleTimer: DispatchSourceTimer?
    private let queue = DispatchQueue(label: "com.biwsantang.dudev.eventrouter", qos: .utility)

    var waitingThreshold: TimeInterval = 5
    var idleThreshold: TimeInterval = 120

    init(onStatusChange: @escaping @Sendable (AgentStatus) -> Void) {
        self.machineName = Host.current().localizedName ?? "Unknown Mac"
        self.onStatusChange = onStatusChange
    }

    func handleLogs(_ records: [LogRecord], resource: OTLPResource?) {
        queue.async { [weak self] in
            guard let self else { return }

            // Extract session ID from resource attributes
            if let sessionID = resource?.attribute(named: "session.id") {
                self.currentSessionID = sessionID
            }

            for record in records {
                self.processLogRecord(record)
            }
        }
    }

    private func processLogRecord(_ record: LogRecord) {
        guard let eventName = record.attribute(named: "event.name") else { return }

        lastEventTime = record.timestamp

        switch eventName {
        case "user_prompt":
            transition(to: .started, message: "Processing prompt")

        case "api_request":
            let model = record.attribute(named: "model") ?? ""
            transition(to: .started, message: "API request (\(model))")

        case "tool_result":
            let toolName = record.attribute(named: "tool_name") ?? "tool"
            let success = record.attribute(named: "success") == "true"
            if success {
                transition(to: .started, message: "Ran \(toolName)")
            } else {
                let error = record.attribute(named: "error") ?? "Tool failed"
                transition(to: .error, message: "\(toolName): \(error)")
            }

        case "api_error":
            let error = record.attribute(named: "error") ?? "API error"
            let statusCode = record.attribute(named: "status_code") ?? ""
            transition(to: .error, message: "\(error) (\(statusCode))")

        case "tool_decision":
            let decision = record.attribute(named: "decision") ?? ""
            if decision == "reject" {
                transition(to: .waiting, message: "Tool rejected by user")
            }

        default:
            break
        }

        resetTimers()
    }

    // MARK: - State Machine

    private func transition(to newStatus: StatusType, message: String) {
        guard newStatus != currentStatus || newStatus == .started else { return }
        currentStatus = newStatus

        let status = AgentStatus(
            machineName: machineName,
            status: newStatus,
            message: message,
            timestamp: .now,
            sessionID: currentSessionID
        )

        onStatusChange(status)
    }

    // MARK: - Timers

    private func resetTimers() {
        waitingTimer?.cancel()
        idleTimer?.cancel()

        // Waiting: no events for 5s after activity → Claude responded, user's turn
        waitingTimer = DispatchSource.makeTimerSource(queue: queue)
        waitingTimer?.schedule(deadline: .now() + waitingThreshold)
        waitingTimer?.setEventHandler { [weak self] in
            guard let self, self.currentStatus == .started else { return }
            self.transition(to: .waiting, message: "Waiting for input")
        }
        waitingTimer?.resume()

        // Idle: no events for 120s → session inactive
        idleTimer = DispatchSource.makeTimerSource(queue: queue)
        idleTimer?.schedule(deadline: .now() + idleThreshold)
        idleTimer?.setEventHandler { [weak self] in
            guard let self else { return }
            self.transition(to: .idle, message: "Session inactive")
        }
        idleTimer?.resume()
    }

    deinit {
        waitingTimer?.cancel()
        idleTimer?.cancel()
    }
}
