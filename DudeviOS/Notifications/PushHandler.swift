import UserNotifications
import DudevShared

enum PushHandler {
    static func requestPermission() async -> Bool {
        do {
            return try await UNUserNotificationCenter.current().requestAuthorization(
                options: [.alert, .badge, .sound]
            )
        } catch {
            return false
        }
    }

    static func scheduleLocalNotification(for status: AgentStatus) {
        let content = UNMutableNotificationContent()
        content.title = "\(status.status.emoji) \(status.machineName)"
        content.body = statusMessage(for: status)
        content.sound = status.status == .waiting ? .default : nil

        let request = UNNotificationRequest(
            identifier: status.id,
            content: content,
            trigger: nil // Deliver immediately
        )

        UNUserNotificationCenter.current().add(request)
    }

    private static func statusMessage(for status: AgentStatus) -> String {
        switch status.status {
        case .started:
            "Claude Code session started"
        case .waiting:
            status.message.isEmpty ? "Waiting for your input" : status.message
        case .completed:
            "Task completed successfully"
        case .error:
            status.message.isEmpty ? "An error occurred" : status.message
        case .idle:
            "Session is idle"
        }
    }
}
