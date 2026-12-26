import SwiftUI

/// Rolls a large number away while another one rolls in, so that the drummer sees that it now means something else.
struct RollTransition: Transition {
    /// How long it takes in seconds: short enough that nobody waits for it.
    static let time: TimeInterval = 0.1
    /// How far a number rolls in points.
    private static let reach: CGFloat = 16

    /// The side to which the number goes.
    let edge: VerticalEdge
    /// Tells whether the drummer wants less motion; then the numbers only fade.
    let hasLessMotion: Bool

    /// How far the number is away in points when it is gone.
    var way: CGFloat { hasLessMotion ? 0 : edge == .top ? -Self.reach : Self.reach }

    func body(content: Content, phase: TransitionPhase) -> some View {
        content
            .opacity(phase.isIdentity ? 1 : 0)
            .offset(y: phase.isIdentity ? 0 : way)
    }
}
