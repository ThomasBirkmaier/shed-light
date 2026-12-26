import SwiftUI

/// Makes a control pale while a finger holds another one, so that the large number clearly belongs to that one.
struct Receding: ViewModifier {
    /// How much of a control stays.
    private static let opacity: Double = 0.3

    /// Tells whether the control steps back.
    let isAway: Bool

    func body(content: Content) -> some View {
        content
            .opacity(isAway ? Self.opacity : 1)
            .animation(.easeOut(duration: RollTransition.time), value: isAway)
    }
}
