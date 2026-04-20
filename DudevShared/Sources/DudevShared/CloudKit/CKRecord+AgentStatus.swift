import CloudKit

public extension CKRecord {
    static let agentStatusType = "AgentStatus"

    convenience init(agentStatus: AgentStatus) {
        let recordID = CKRecord.ID(recordName: agentStatus.id)
        self.init(recordType: Self.agentStatusType, recordID: recordID)
        self["machineName"] = agentStatus.machineName as CKRecordValue
        self["status"] = agentStatus.status.rawValue as CKRecordValue
        self["message"] = agentStatus.message as CKRecordValue
        self["timestamp"] = agentStatus.timestamp as CKRecordValue
        self["sessionID"] = agentStatus.sessionID as CKRecordValue
    }

    func toAgentStatus() -> AgentStatus? {
        guard
            let machineName = self["machineName"] as? String,
            let statusRaw = self["status"] as? String,
            let status = StatusType(rawValue: statusRaw),
            let timestamp = self["timestamp"] as? Date,
            let sessionID = self["sessionID"] as? String
        else { return nil }

        let message = self["message"] as? String ?? ""

        return AgentStatus(
            machineName: machineName,
            status: status,
            message: message,
            timestamp: timestamp,
            sessionID: sessionID
        )
    }
}
