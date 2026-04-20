import SwiftUI
import DudevShared

struct MenuBarView: View {
    @Bindable var appState: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if !appState.iCloudAvailable {
                iCloudBanner
            }

            statusSection

            Divider()

            if !appState.serverRunning {
                setupHint
                Divider()
            }

            bottomBar
        }
        .padding()
        .frame(width: 280)
        .task {
            await checkiCloud()
            appState.startServer()
        }
    }

    // MARK: - Status

    private var statusSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: appState.currentStatus.sfSymbol)
                    .foregroundStyle(appState.currentStatus.tintColor)
                    .font(.title2)
                VStack(alignment: .leading, spacing: 2) {
                    Text(appState.currentStatus.displayName)
                        .font(.headline)
                    if let lastUpdated = appState.lastUpdated {
                        Text(lastUpdated, style: .relative)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
            }

            if !appState.currentMessage.isEmpty {
                Text(appState.currentMessage)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
            }

            if !appState.sessionID.isEmpty {
                Text("Session: \(String(appState.sessionID.prefix(8)))...")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .monospaced()
            }
        }
    }

    // MARK: - Setup Hint

    private var setupHint: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Add to your shell profile:")
                .font(.caption)
                .foregroundStyle(.secondary)

            let snippet = """
            export CLAUDE_CODE_ENABLE_TELEMETRY=1
            export OTEL_LOGS_EXPORTER=otlp
            export OTEL_EXPORTER_OTLP_PROTOCOL=http/json
            export OTEL_EXPORTER_OTLP_ENDPOINT=http://localhost:\(appState.serverPort)
            """

            Text(snippet)
                .font(.system(size: 9, design: .monospaced))
                .foregroundStyle(.secondary)
                .textSelection(.enabled)

            Button("Copy to Clipboard") {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(snippet, forType: .string)
            }
            .controlSize(.small)
        }
    }

    // MARK: - Bottom Bar

    private var bottomBar: some View {
        HStack {
            Text(appState.machineName)
                .font(.caption2)
                .foregroundStyle(.tertiary)

            Spacer()

            Circle()
                .fill(appState.serverRunning ? .green : .red)
                .frame(width: 6, height: 6)
            Text(appState.serverRunning ? "Listening :\(appState.serverPort)" : "Server stopped")
                .font(.caption2)
                .foregroundStyle(.secondary)

            SettingsLink {
                Image(systemName: "gear")
                    .font(.caption)
            }
            .buttonStyle(.plain)

            Button {
                NSApplication.shared.terminate(nil)
            } label: {
                Image(systemName: "power")
                    .font(.caption)
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - iCloud Banner

    private var iCloudBanner: some View {
        HStack(spacing: 6) {
            Image(systemName: "exclamationmark.icloud")
                .foregroundStyle(.orange)
            Text("Sign in to iCloud to sync")
                .font(.caption)
        }
        .padding(8)
        .frame(maxWidth: .infinity)
        .background(.orange.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }

    // MARK: - Actions

    private func checkiCloud() async {
        do {
            let status = try await CloudKitManager.shared.checkAccountStatus()
            appState.iCloudAvailable = status == .available
        } catch {
            appState.iCloudAvailable = false
        }
    }
}
