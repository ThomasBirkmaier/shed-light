import SwiftUI

/// The name above a list whose lines do not say themselves what they are.
struct GroupHeading: View {
    /// The space above the name in points.
    private static let space: CGFloat = 18

    /// The name.
    let title: String

    var body: some View {
        Text(title)
            .textSize(Theme.TextSize.choice)
            .foregroundStyle(.mutedInk)
            .padding(.top, Self.space)
            .padding(.bottom, Theme.smallSpacing)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}
