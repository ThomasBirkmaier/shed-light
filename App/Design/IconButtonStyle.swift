import SwiftUI

/// A button that shows only a sign, and that reacts everywhere in the area that a finger needs.
struct IconButtonStyle: ButtonStyle {
    /// The size of the sign in points.
    let size: CGFloat
    /// The color of the sign.
    let color: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .labelStyle(.iconOnly)
            .font(.system(size: size))
            .foregroundStyle(color)
            .frame(width: Theme.touchSize, height: Theme.touchSize)
            .contentShape(.rect)
            .opacity(configuration.isPressed ? Theme.restingOpacity : 1)
    }
}
