import SwiftUI

/// The title of a group of settings in a menu.
struct MenuHeading: View {
    /// The title.
    let title: String

    var body: some View {
        Text(title)
            .font(.system(size: Theme.TextSize.note, weight: .semibold))
            .foregroundStyle(.mutedInk)
            .padding(.top, Theme.margin)
            .accessibilityAddTraits(.isHeader)
    }
}
