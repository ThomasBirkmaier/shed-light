import SwiftUI

/// A thin line between two parts of a screen.
struct HairlineView: View {
    /// The width of the line in points.
    private static let width: CGFloat = 1

    var body: some View {
        Rectangle()
            .fill(.hairline)
            .frame(height: Self.width)
    }
}
