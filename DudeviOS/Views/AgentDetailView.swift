import SwiftUI
import DudevShared

struct AgentDetailView: View {
    let agent: AgentStatus

    var body: some View {
        List {
            Section {
                HStack {
                    StatusBadge(status: agent.status)
                        .frame(width: 48, height: 48)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(agent.status.displayName)
                            .font(.title2.bold())
                        Text(agent.machineName)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 4)
            }

            if !agent.message.isEmpty {
                Section("Message") {
                    Text(agent.message)
                        .font(.body)
                }
            }

            Section("Details") {
                LabeledContent("Last Updated") {
                    Text(agent.timestamp, style: .relative)
                }
                LabeledContent("Timestamp") {
                    Text(agent.timestamp, format: .dateTime)
                }
                LabeledContent("Session") {
                    Text(agent.sessionID)
                        .font(.caption)
                        .monospaced()
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
            }
        }
        .navigationTitle(agent.machineName)
        .navigationBarTitleDisplayMode(.inline)
    }
}
