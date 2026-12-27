import SwiftUI

/// The space between two groups of settings, with a thin line in its middle.
struct GroupLine: View {
    /// The space above and below the line in points.
    private static let space: CGFloat = 9

    var body: some View {
        HairlineView()
            .padding(.vertical, Self.space)
    }
}
