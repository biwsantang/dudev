import SwiftUI
import DudevShared

enum StatusIconProvider {
    static func image(for status: StatusType) -> Image {
        Image(systemName: status.sfSymbol)
    }

    static func menuBarSystemImage(for status: StatusType) -> String {
        switch status {
        case .started: "play.circle"
        case .waiting: "exclamationmark.bubble"
        case .completed: "checkmark.circle"
        case .error: "xmark.octagon"
        case .idle: "moon"
        }
    }
}
