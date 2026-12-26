import CoreFoundation

/// Finds the place beside a finger where the hand does not cover the bubble with a value.
struct BubblePlace {
    /// The measures in points.
    private enum Metrics {
        /// The space between the finger and the bubble: above it, or beside it if the iPhone lies on its side.
        static let spaceAbove: CGFloat = 46
        static let spaceBeside: CGFloat = 52
        /// The space where there is no room above: below the finger, and to its left.
        static let spaceBelow: CGFloat = 26
        static let spaceLeft: CGFloat = 30
        /// The height below which there is no room beside a finger if the iPhone lies on its side: over the notes,
        /// where the bubble would hide the line that the finger marks, and over the controls at the camera island.
        static let leastHeight: CGFloat = 110
        static let leastControlHeight: CGFloat = 70
        /// The width at both sides of the screen in which these controls lie.
        static let controlReach: CGFloat = 242
        /// The space between the bubble and the edge of the screen.
        static let edge: CGFloat = 8
        static let sideEdge: CGFloat = 10
    }

    /// The width and the height of the bubble.
    let size: CGFloat
    /// The size of the screen.
    let screen: CGSize
    /// Tells whether the iPhone lies on its side.
    let isWide: Bool

    /// Returns the middle of the bubble for a finger.
    func center(beside finger: CGPoint) -> CGPoint {
        let radius: CGFloat = size.half
        let above: CGFloat = finger.y - Metrics.spaceAbove - radius
        guard isWide else {
            guard above - radius >= Metrics.edge else {
                return below(finger)
            }
            let last: CGFloat = screen.width - Metrics.sideEdge - radius
            return CGPoint(x: min(max(finger.x, Metrics.sideEdge + radius), last), y: above)
        }
        let isAtControls: Bool =
            finger.x < Metrics.controlReach || finger.x > screen.width - Metrics.controlReach
        let hasRoomLeft: Bool = finger.x - Metrics.spaceBeside - size >= Metrics.edge
        guard hasRoomLeft else {
            // At the left edge the bubble stands above the finger, or else at its right.
            return above - radius >= Metrics.edge
                ? CGPoint(x: max(finger.x, Metrics.edge + radius), y: above)
                : beside(finger, toRight: true)
        }
        return finger.y < (isAtControls ? Metrics.leastControlHeight : Metrics.leastHeight)
            ? below(finger) : beside(finger, toRight: false)
    }

    /// The place below the finger, a little to its left.
    private func below(_ finger: CGPoint) -> CGPoint {
        CGPoint(
            x: max(Metrics.edge, finger.x - size - Metrics.spaceLeft) + size.half,
            y: finger.y + Metrics.spaceBelow + size.half
        )
    }

    /// The place beside the finger.
    private func beside(_ finger: CGPoint, toRight isRight: Bool) -> CGPoint {
        let distance: CGFloat = Metrics.spaceBeside + size.half
        let first: CGFloat = Metrics.edge + size.half
        return CGPoint(
            x: finger.x + (isRight ? distance : -distance),
            y: min(max(finger.y, first), screen.height - first)
        )
    }
}
