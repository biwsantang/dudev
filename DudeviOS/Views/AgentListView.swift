import SwiftUI
import DudevShared

struct AgentListView: View {
    @Bindable var viewModel: AgentListViewModel
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        NavigationStack {
            Group {
                if !viewModel.iCloudAvailable {
                    iCloudUnavailable
                } else if viewModel.agents.isEmpty && !viewModel.isLoading {
                    emptyState
                } else {
                    agentList
                }
            }
            .navigationTitle("DuDev")
            .refreshable {
                await viewModel.refresh()
            }
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .active {
                    Task { await viewModel.refresh() }
                }
            }
        }
    }

    private var agentList: some View {
        List(viewModel.agents) { agent in
            NavigationLink {
                AgentDetailView(agent: agent)
            } label: {
                AgentRow(agent: agent)
            }
        }
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("No Machines", systemImage: "desktopcomputer")
        } description: {
            Text("Install DuDev on your Mac to start monitoring Claude Code activity.")
        }
    }

    private var iCloudUnavailable: some View {
        ContentUnavailableView {
            Label("iCloud Required", systemImage: "exclamationmark.icloud")
        } description: {
            Text("Sign in to iCloud in Settings to receive status updates from your Macs.")
        }
    }
}

private struct AgentRow: View {
    let agent: AgentStatus

    var body: some View {
        HStack(spacing: 12) {
            StatusBadge(status: agent.status)
                .frame(width: 36, height: 36)

            VStack(alignment: .leading, spacing: 2) {
                Text(agent.machineName)
                    .font(.headline)
                if !agent.message.isEmpty {
                    Text(agent.message)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer()

            Text(agent.relativeTimestamp)
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 4)
    }
}
