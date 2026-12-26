import SwiftUI

/// The name of a group in the library, below a thin line.
struct LibraryHeading: View {
    /// The measures in points.
    private enum Metrics {
        static let outerSpace: CGFloat = 22
        static let above: CGFloat = 12
        static let below: CGFloat = 10
    }

    /// The name.
    let title: String

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.above) {
            HairlineView()
            Text(title)
                .font(.system(size: Theme.TextSize.body, weight: .semibold))
                .accessibilityAddTraits(.isHeader)
        }
        .padding(.top, Metrics.outerSpace)
        .padding(.bottom, Metrics.below)
    }
}
