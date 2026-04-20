import Foundation
import CloudKit

@Observable
public final class AgentStatus: Identifiable, @unchecked Sendable {
    public let id: String
    public var machineName: String
    public var status: StatusType
    public var message: String
    public var timestamp: Date
    public var sessionID: String

    public init(
        machineName: String,
        status: StatusType,
        message: String = "",
        timestamp: Date = .now,
        sessionID: String = ""
    ) {
        self.id = "\(machineName)-\(sessionID)"
        self.machineName = machineName
        self.status = status
        self.message = message
        self.timestamp = timestamp
        self.sessionID = sessionID
    }

    public var relativeTimestamp: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: timestamp, relativeTo: .now)
    }
}
