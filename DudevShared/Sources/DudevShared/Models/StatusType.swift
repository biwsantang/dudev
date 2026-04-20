import SwiftUI

public enum StatusType: String, Codable, CaseIterable, Sendable {
    case started
    case waiting
    case completed
    case error
    case idle

    public var sfSymbol: String {
        switch self {
        case .started: "play.circle.fill"
        case .waiting: "exclamationmark.bubble.fill"
        case .completed: "checkmark.circle.fill"
        case .error: "xmark.octagon.fill"
        case .idle: "moon.fill"
        }
    }

    public var tintColor: Color {
        switch self {
        case .started: .blue
        case .waiting: .orange
        case .completed: .green
        case .error: .red
        case .idle: .secondary
        }
    }

    public var displayName: String {
        rawValue.capitalized
    }

    public var emoji: String {
        switch self {
        case .started: "▶️"
        case .waiting: "⏳"
        case .completed: "✅"
        case .error: "❌"
        case .idle: "💤"
        }
    }
}
