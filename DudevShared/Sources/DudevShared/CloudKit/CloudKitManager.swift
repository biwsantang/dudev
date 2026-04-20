import CloudKit

public actor CloudKitManager {
    public static let shared = CloudKitManager()

    private let container = CKContainer(identifier: "iCloud.com.biwsantang.dudev")
    private var database: CKDatabase { container.privateCloudDatabase }

    private init() {}

    // MARK: - Save

    public func save(_ status: AgentStatus) async throws {
        let record = CKRecord(agentStatus: status)
        let operation = CKModifyRecordsOperation(
            recordsToSave: [record],
            recordIDsToDelete: nil
        )
        operation.savePolicy = .changedKeys
        operation.qualityOfService = .userInitiated

        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            operation.modifyRecordsResultBlock = { result in
                switch result {
                case .success:
                    continuation.resume()
                case .failure(let error):
                    continuation.resume(throwing: error)
                }
            }
            database.add(operation)
        }
    }

    // MARK: - Fetch

    public func fetchLatestStatuses() async throws -> [AgentStatus] {
        let query = CKQuery(
            recordType: CKRecord.agentStatusType,
            predicate: NSPredicate(value: true)
        )
        query.sortDescriptors = [NSSortDescriptor(key: "timestamp", ascending: false)]

        let (results, _) = try await database.records(matching: query, resultsLimit: 50)

        return results.compactMap { _, result in
            guard case .success(let record) = result else { return nil }
            return record.toAgentStatus()
        }
    }

    // MARK: - Subscription

    public func subscribeToChanges() async throws {
        let subscriptionID = "agent-status-changes"

        // Check if already subscribed
        do {
            _ = try await database.subscription(for: subscriptionID)
            return // Already exists
        } catch {
            // Not found, create it
        }

        let subscription = CKQuerySubscription(
            recordType: CKRecord.agentStatusType,
            predicate: NSPredicate(value: true),
            subscriptionID: subscriptionID,
            options: [.firesOnRecordCreation, .firesOnRecordUpdate]
        )

        let notificationInfo = CKSubscription.NotificationInfo()
        notificationInfo.shouldSendContentAvailable = true
        notificationInfo.desiredKeys = ["machineName", "status", "message", "timestamp", "sessionID"]
        subscription.notificationInfo = notificationInfo

        try await database.save(subscription)
    }

    // MARK: - Handle Notification

    public func handleNotification(_ userInfo: [String: Any]) async throws -> AgentStatus? {
        let notification = CKNotification(fromRemoteNotificationDictionary: userInfo)
        guard let queryNotification = notification as? CKQueryNotification,
              let recordID = queryNotification.recordID else {
            return nil
        }

        let record = try await database.record(for: recordID)
        return record.toAgentStatus()
    }

    // MARK: - Account Status

    public func checkAccountStatus() async throws -> CKAccountStatus {
        try await container.accountStatus()
    }
}
