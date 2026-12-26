import SwiftUI

/// A value that a drummer sets with a slider, in one line with its name.
struct SliderRow: View {
    /// The width of the name in points.
    private static let nameWidth: CGFloat = 78
    /// The width of the value in points.
    private static let valueWidth: CGFloat = 58

    /// The name of the value.
    let name: String
    /// The value.
    @Binding var value: Double
    /// The smallest and the largest value.
    let range: ClosedRange<Double>
    /// The value in words.
    let text: String
    /// Hears about the end of a movement.
    let finish: () -> Void

    var body: some View {
        HStack(spacing: Theme.spacing) {
            Text(name)
                .font(.system(size: Theme.TextSize.body))
                .frame(width: Self.nameWidth, alignment: .leading)
            Slider(value: $value, in: range) {
                Text(name)
            } onEditingChanged: { isMoving in
                if !isMoving {
                    finish()
                }
            }
            .tint(.ink)
            .accessibilityValue(text)
            Text(text)
                .font(.system(size: Theme.TextSize.detail))
                .monospacedDigit()
                .foregroundStyle(.mutedInk)
                .frame(width: Self.valueWidth, alignment: .trailing)
                .accessibilityHidden(true)
        }
        .frame(minHeight: Theme.touchSize)
    }
}
