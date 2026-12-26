import SwiftUI

/// The name of a group of settings in a panel.
struct PanelHeading: View {
    /// The name.
    let title: String

    var body: some View {
        Text(title)
            .font(.system(size: Theme.TextSize.detail, weight: .semibold))
            .padding(.top, Theme.margin)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}
