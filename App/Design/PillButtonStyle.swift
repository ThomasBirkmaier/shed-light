import SwiftUI

/// A small button with round ends, which reacts everywhere in the height that a finger needs.
struct PillButtonStyle: ButtonStyle {
    /// The measures in points.
    private enum Metrics {
        static let height: CGFloat = 28
        static let padding: CGFloat = 13
    }

    /// Tells whether the button stands out, or has only an outline.
    let isFilled: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: Theme.TextSize.choice, weight: .semibold))
            .lineLimit(1)
            .fixedSize()
            .foregroundStyle(isFilled ? .stage : .ink)
            .padding(.horizontal, Metrics.padding)
            .frame(height: Metrics.height)
            .background {
                Capsule()
                    .fill(isFilled ? .ink : .clear)
                    .stroke(isFilled ? .clear : .faintInk)
            }
            .frame(minHeight: Theme.touchSize)
            .contentShape(.rect)
            .opacity(configuration.isPressed ? Theme.restingOpacity : 1)
    }
}
