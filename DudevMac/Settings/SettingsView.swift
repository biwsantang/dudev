import SwiftUI
import ServiceManagement
import DudevShared

struct SettingsView: View {
    @Bindable var appState: AppState

    @State private var launchAtLogin = false
    @State private var idleTimeout: Double = 120

    var body: some View {
        Form {
            Section("Server") {
                LabeledContent("Status") {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(appState.serverRunning ? .green : .red)
                            .frame(width: 8, height: 8)
                        Text(appState.serverRunning ? "Running" : "Stopped")
                    }
                }
                LabeledContent("Port") {
                    Text("\(appState.serverPort)")
                        .monospacedDigit()
                }
                LabeledContent("Endpoint") {
                    Text("http://localhost:\(appState.serverPort)")
                        .font(.caption)
                        .monospaced()
                        .foregroundStyle(.secondary)
                }
            }

            Section("Claude Code Setup") {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Add these environment variables to your shell profile (.zshrc):")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    let snippet = """
                    export CLAUDE_CODE_ENABLE_TELEMETRY=1
                    export OTEL_LOGS_EXPORTER=otlp
                    export OTEL_EXPORTER_OTLP_PROTOCOL=http/json
                    export OTEL_EXPORTER_OTLP_ENDPOINT=http://localhost:\(appState.serverPort)
                    """

                    Text(snippet)
                        .font(.system(size: 11, design: .monospaced))
                        .padding(8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.quaternary)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                        .textSelection(.enabled)

                    Button("Copy to Clipboard") {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(snippet, forType: .string)
                    }
                    .controlSize(.small)
                }
            }

            Section("Timeouts") {
                LabeledContent("Idle Timeout") {
                    HStack {
                        Slider(value: $idleTimeout, in: 30...600, step: 30)
                        Text("\(Int(idleTimeout))s")
                            .monospacedDigit()
                            .frame(width: 40)
                    }
                }
            }

            Section("General") {
                Toggle("Launch at Login", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { _, newValue in
                        toggleLaunchAtLogin(newValue)
                    }
            }

            Section("Info") {
                LabeledContent("Machine Name") {
                    Text(appState.machineName)
                        .foregroundStyle(.secondary)
                }
                LabeledContent("iCloud") {
                    Text(appState.iCloudAvailable ? "Connected" : "Not Available")
                        .foregroundStyle(appState.iCloudAvailable ? .green : .orange)
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 480, height: 420)
        .onAppear {
            launchAtLogin = SMAppService.mainApp.status == .enabled
        }
    }

    private func toggleLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            launchAtLogin = SMAppService.mainApp.status == .enabled
        }
    }
}
