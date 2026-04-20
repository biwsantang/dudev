import SwiftUI
import DudevShared

@main
struct DudeviOSApp: App {
    @UIApplicationDelegateAdaptor private var appDelegate: AppDelegate
    @State private var viewModel = AgentListViewModel()

    var body: some Scene {
        WindowGroup {
            AgentListView(viewModel: viewModel)
                .task {
                    await viewModel.setup()
                }
                .onReceive(NotificationCenter.default.publisher(for: .didReceiveRemoteNotification)) { notification in
                    guard let userInfo = notification.userInfo as? [String: Any] else { return }
                    Task { await viewModel.handleNotification(userInfo) }
                }
        }
    }
}

extension Notification.Name {
    static let didReceiveRemoteNotification = Notification.Name("didReceiveRemoteNotification")
}

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        application.registerForRemoteNotifications()
        return true
    }

    func application(
        _ application: UIApplication,
        didReceiveRemoteNotification userInfo: [AnyHashable: Any],
        fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void
    ) {
        NotificationCenter.default.post(
            name: .didReceiveRemoteNotification,
            object: nil,
            userInfo: userInfo
        )
        completionHandler(.newData)
    }

    func application(
        _ application: UIApplication,
        didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
    ) {}

    func application(
        _ application: UIApplication,
        didFailToRegisterForRemoteNotificationsWithError error: Error
    ) {}
}

@MainActor @Observable
final class AgentListViewModel {
    var agents: [AgentStatus] = []
    var isLoading = false
    var iCloudAvailable = true

    func setup() async {
        await checkiCloud()
        await subscribeToChanges()
        await refresh()
    }

    func refresh() async {
        isLoading = true
        defer { isLoading = false }

        do {
            let statuses = try await CloudKitManager.shared.fetchLatestStatuses()
            // Group by machine, keep latest per machine
            var latest: [String: AgentStatus] = [:]
            for status in statuses {
                if let existing = latest[status.machineName] {
                    if status.timestamp > existing.timestamp {
                        latest[status.machineName] = status
                    }
                } else {
                    latest[status.machineName] = status
                }
            }
            agents = latest.values.sorted { $0.timestamp > $1.timestamp }
        } catch {
            // Keep existing data on error
        }
    }

    func handleNotification(_ userInfo: sending [String: Any]) async {
        do {
            if let status = try await CloudKitManager.shared.handleNotification(userInfo) {
                updateOrInsert(status)
            }
        } catch {
            await refresh()
        }
    }

    private func updateOrInsert(_ status: AgentStatus) {
        if let index = agents.firstIndex(where: { $0.machineName == status.machineName }) {
            agents[index] = status
        } else {
            agents.insert(status, at: 0)
        }
        agents.sort { $0.timestamp > $1.timestamp }
    }

    private func checkiCloud() async {
        do {
            let status = try await CloudKitManager.shared.checkAccountStatus()
            iCloudAvailable = status == .available
        } catch {
            iCloudAvailable = false
        }
    }

    private func subscribeToChanges() async {
        try? await CloudKitManager.shared.subscribeToChanges()
    }
}
