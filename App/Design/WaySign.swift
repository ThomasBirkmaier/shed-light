import SwiftUI

/// The sign at the end of a row that leads to another page.
struct WaySign: View {
    /// The size of the sign in points.
    private let size: CGFloat = 11

    var body: some View {
        Image(systemName: "chevron.right")
            .textSize(size, weight: .medium)
            .foregroundStyle(.faintInk)
            .accessibilityHidden(true)
    }
}
