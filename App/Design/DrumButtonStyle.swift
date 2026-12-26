import SwiftUI

/// The look of a round button: a drum from above, with its rim, a gap and its head.
struct DrumButtonStyle: ButtonStyle {
    /// The space between the edge of the button and the head, in points.
    private static let gap: CGFloat = 5.5
    /// How much smaller the head gets under a finger, in points.
    private static let pressedGap: CGFloat = 7
    /// The size of the symbol in points.
    private static let symbolSize: CGFloat = 18

    /// The size of the button in points.
    let size: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .labelStyle(.iconOnly)
            .font(.system(size: Self.symbolSize))
            .foregroundStyle(.ink)
            .frame(width: size, height: size)
            .background {
                Circle()
                    .strokeBorder(.rim)
                Circle()
                    .fill(configuration.isPressed ? .pressedSkin : .skin)
                    .padding(configuration.isPressed ? Self.pressedGap : Self.gap)
            }
            .contentShape(.circle)
    }
}
