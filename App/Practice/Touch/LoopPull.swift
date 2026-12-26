import Foundation

/// A view of the song that shrinks while a finger pulls an end of a loop beyond it, so that both ends stay in view.
///
/// The place under the finger stays under the finger. The notes and the line of the song work the same way: a place can
/// count in sixteenth notes or in bars.
struct LoopPull {
    /// The space at both edges in which a resting finger lets the loop grow, in points.
    private static let edge: Double = 34
    /// How long a finger rests there before the loop grows, in seconds.
    private static let edgeRest: TimeInterval = 0.5
    /// The smallest share of the view on one side of the finger.
    private static let leastShare: Double = 0.06
    /// The space beside the end of a loop, as a share of the view.
    private static let endSpace: Double = 0.03
    /// The time in seconds in which the largest part of a change is done: at the side of the finger, and at the other.
    private static let nearTime: Double = 0.025
    private static let farTime: Double = 0.09
    /// The distance from the end of the song at which the last bar counts.
    private static let lastStep: Double = 0.01

    /// The part of the song that is in view.
    private(set) var view: Range<Double>
    /// The place under the finger.
    private(set) var place: Double

    /// Moves the finger, or lets it rest for a while.
    ///
    /// - Parameters:
    ///   - x: The distance of the finger from the left edge of the view in points.
    ///   - width: The width of the view in points.
    ///   - view: The part of the song that was in view.
    ///   - end: The end of the song.
    ///   - time: The time since the last step in seconds.
    ///   - rest: How long the finger has been at an edge of the view, in seconds.
    ///   - loop: Returns the loop that a finger at a place makes.
    init(
        at x: Double,
        ofWidth width: Double,
        in view: Range<Double>,
        until end: Double,
        after time: TimeInterval,
        restingAtEdgeFor rest: TimeInterval,
        loop: (Double) -> Range<Double>
    ) {
        let length: Double = view.length
        let share: Double = (x / width).clamped(to: 0...1)
        let drift: Double = rest > Self.edgeRest ? Self.push(at: x, ofWidth: width) : 0
        let finger: Double = view.lowerBound + share * length + drift * length * time
        let reached: Double = finger.clamped(to: 0...end - Self.lastStep)
        let wanted: Range<Double> = loop(reached)
        let space: ClosedRange<Double> = 0...Self.endSpace * length
        let left: Double = max(share, Self.leastShare)
        let right: Double = max(1 - share, Self.leastShare)
        let toStart: Double = reached - wanted.lowerBound
        let toEnd: Double = wanted.upperBound - reached
        // The far end of the loop comes into view fast, the near one slowly, because it jumps from bar to bar.
        let isAtEnd: Bool = reached > wanted.middle
        let far: Double =
            isAtEnd
            ? (toStart + (wanted.lowerBound - view.lowerBound).clamped(to: space)) / left
            : (toEnd + (view.upperBound - wanted.upperBound).clamped(to: space)) / right
        let near: Double = isAtEnd ? toEnd / right : toStart / left
        let growth: Double = max(
            0,
            (far - length) * (1 - exp(-time / Self.nearTime)),
            (near - length) * (1 - exp(-time / Self.farTime))
        )
        // The view may show a little space beside the song, which must not jump away.
        let shown: Double = min(max(end, length), length + growth)
        let first: Double = min(0, view.lowerBound)
        let last: Double = max(first, max(end, view.upperBound) - shown)
        let start: Double = (reached - share * shown).clamped(to: first...last)
        self.view = start..<start + shown
        place = reached
    }

    /// Returns how long a finger has been at an edge of the view.
    ///
    /// - Parameters:
    ///   - rest: The time until the last step in seconds.
    ///   - time: The time since then in seconds.
    ///   - x: The distance of the finger from the left edge of the view in points.
    ///   - width: The width of the view in points.
    /// - Returns: The time in seconds, which is 0 away from the edges.
    static func edgeTime(
        _ rest: TimeInterval,
        after time: TimeInterval,
        at x: Double,
        ofWidth width: Double
    ) -> TimeInterval {
        push(at: x, ofWidth: width) == 0 ? 0 : rest + time
    }

    /// Returns how far a finger is within an edge of the view, from -1 at the left one to 1 at the right one.
    private static func push(at x: Double, ofWidth width: Double) -> Double {
        ((x - width + edge) / edge).clamped(to: 0...1) - ((edge - x) / edge).clamped(to: 0...1)
    }
}
