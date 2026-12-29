import SwiftUI

/// The small sign at the end of a row that opens a list of choices.
struct MenuSign: View {
    /// The size of the sign in points.
    private static let size: CGFloat = 10

    var body: some View {
        Image(systemName: "chevron.up.chevron.down")
            .textSize(Self.size, weight: .medium)
            .foregroundStyle(.faintInk)
            .accessibilityHidden(true)
    }
}
