import SwiftUI

/// The name of a choice, which has a line below it if it is the chosen one.
struct ChoiceWord: View {
    /// The measures of the line in points.
    private enum Metrics {
        static let lineWidth: CGFloat = 1.5
        static let lineDistance: CGFloat = 5
    }

    /// The name.
    let title: String
    /// Tells whether the drummer has chosen it.
    let isChosen: Bool

    var body: some View {
        // The wider form always takes its space, so that no word moves when another one is chosen.
        Text(title)
            .textSize(Theme.TextSize.choice, weight: .medium)
            .hidden()
            .overlay {
                Text(title)
                    .textSize(Theme.TextSize.choice, weight: isChosen ? .medium : .regular)
                    .foregroundStyle(isChosen ? .ink : .mutedInk)
            }
            .lineLimit(1)
            .fixedSize()
            .overlay(alignment: .bottom) {
                Capsule()
                    .fill(isChosen ? .ink : .clear)
                    .frame(height: Metrics.lineWidth)
                    .offset(y: Metrics.lineDistance)
            }
    }
}
