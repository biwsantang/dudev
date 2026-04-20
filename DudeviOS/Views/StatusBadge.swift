import SwiftUI
import DudevShared

struct StatusBadge: View {
    let status: StatusType

    var body: some View {
        Image(systemName: status.sfSymbol)
            .font(.title3)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(status.tintColor, in: RoundedRectangle(cornerRadius: 8))
    }
}
