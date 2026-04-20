import SwiftUI
import DudevShared

@main
struct DudevMacApp: App {
    @State private var appState = AppState()

    var body: some Scene {
        MenuBarExtra {
            MenuBarView(appState: appState)
        } label: {
            Label("DuDev", systemImage: appState.currentStatus.sfSymbol)
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView(appState: appState)
        }
    }
}

@MainActor @Observable
final class AppState {
    var currentStatus: StatusType = .idle
    var currentMessage: String = ""
    var lastUpdated: Date? = nil
    var sessionID: String = ""
    var serverRunning: Bool = false
    var serverPort: Int = 4318
    var iCloudAvailable: Bool = true

    private var otlpServer: OTLPServer?
    private var eventRouter: EventRouter?

    var machineName: String {
        Host.current().localizedName ?? "Unknown Mac"
    }

    func startServer() {
        let eventRouter = EventRouter { status in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.currentStatus = status.status
                self.currentMessage = status.message
                self.lastUpdated = status.timestamp
                self.sessionID = status.sessionID
            }
            Task {
                try? await CloudKitManager.shared.save(status)
            }
        }

        self.eventRouter = eventRouter

        let server = OTLPServer(
            port: serverPort,
            onLogsReceived: { records, resource in
                eventRouter.handleLogs(records, resource: resource)
            }
        )
        self.otlpServer = server

        serverRunning = true

        Task.detached {
            do {
                try await server.start()
            } catch {
                await MainActor.run { [weak self] in
                    self?.serverRunning = false
                    self?.currentMessage = "Server error: \(error.localizedDescription)"
                }
            }
        }
    }
}
