import SwiftUI

/// One gesture of the practice screen: its moving picture, what the finger does, and what happens then.
struct GestureHintRow: View {
    /// The measures in points.
    private enum Metrics {
        /// The space between the picture and the words.
        static let spacing: CGFloat = 16
        /// The space above and below the gesture on an upright iPhone, and on one on its side.
        static let space: CGFloat = 12
        static let wideSpace: CGFloat = 7
    }

    /// The gesture.
    let hint: GestureHint

    /// Tells whether the iPhone lies on its side.
    @Environment(\.verticalSizeClass)
    private var verticalSizeClass: UserInterfaceSizeClass?

    var body: some View {
        VStack(spacing: 0) {
            HairlineView()
            HStack(spacing: Metrics.spacing) {
                GestureSign(motif: hint.motif)
                VStack(alignment: .leading, spacing: 0) {
                    Text(hint.title)
                        .font(.system(size: Theme.TextSize.hint, weight: .semibold))
                        .foregroundStyle(.ink)
                    Text(hint.text)
                        .font(.system(size: Theme.TextSize.detail))
                        .foregroundStyle(.mutedInk)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, verticalSizeClass == .compact ? Metrics.wideSpace : Metrics.space)
        }
        .accessibilityElement(children: .combine)
    }
}
