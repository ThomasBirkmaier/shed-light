import SwiftUI

/// An explanation at the end of a menu.
struct MenuNote: View {
    /// The explanation.
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: Theme.TextSize.note))
            .foregroundStyle(.mutedInk)
            .padding(.top, Theme.margin)
            .fixedSize(horizontal: false, vertical: true)
    }
}
