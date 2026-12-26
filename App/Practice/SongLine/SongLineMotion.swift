import Foundation

/// The moving parts of the line of the song: they glide to a new place, so that the eye can follow.
struct SongLineMotion: Equatable {
    /// Where everything has to go.
    struct Target: Equatable {
        /// The width of a bar in points.
        var barWidth: Double
        /// The place in the middle of the line in bars.
        var center: Double
        /// The bars that repeat, or nothing if the whole song does.
        var loop: Range<Double>?
    }

    /// The time in seconds in which the largest part of a way is done.
    private static let timeConstant: Double = 0.07
    /// The time in seconds in which the frame of the loop appears or disappears.
    private static let fadeTime: Double = 0.14
    /// The distance in points below which something has arrived.
    private static let smallestWay: Double = 0.3
    /// The difference of the width of a bar in points below which it has arrived.
    private static let smallestStretch: Double = 0.02
    /// How much wider than the loop its frame starts, in bars at each side.
    private static let startReach: Double = 0.5

    /// The width of a bar in points.
    var barWidth: Double
    /// The place in the middle of the line in bars.
    var center: Double
    /// The bars in the frame of the loop, or nothing without a frame.
    private(set) var loop: Range<Double>?
    /// How much of the frame of the loop is there, from 0 to 1.
    private(set) var loopOpacity: Double

    /// Puts everything at its place at once.
    init(at target: Target) {
        barWidth = target.barWidth
        center = target.center
        loop = target.loop
        loopOpacity = target.loop == nil ? 0 : 1
    }

    /// Moves a value by a share of its way, or to its end if that is near.
    private static func step(from value: Double, to end: Double, share: Double, reach: Double) -> Double {
        abs(end - value) <= reach ? end : value + (end - value) * share
    }

    /// Moves everything on.
    ///
    /// - Parameters:
    ///   - target: Where everything has to go.
    ///   - time: The time since the last step in seconds.
    mutating func approach(_ target: Target, after time: TimeInterval) {
        let share: Double = 1 - exp(-time / Self.timeConstant)
        barWidth = Self.step(from: barWidth, to: target.barWidth, share: share, reach: Self.smallestStretch)
        let reach: Double = Self.smallestWay / barWidth
        center = Self.step(from: center, to: target.center, share: share, reach: reach)
        guard let goal: Range<Double> = target.loop else {
            loopOpacity = max(0, loopOpacity - time / Self.fadeTime)
            if loopOpacity == 0 {
                loop = nil
            }
            return
        }
        let start: Range<Double> =
            loop ?? goal.lowerBound - Self.startReach..<goal.upperBound + Self.startReach
        let first: Double = Self.step(from: start.lowerBound, to: goal.lowerBound, share: share, reach: reach)
        let last: Double = Self.step(from: start.upperBound, to: goal.upperBound, share: share, reach: reach)
        loop = min(first, last)..<max(first, last)
        loopOpacity = min(1, loopOpacity + time / Self.fadeTime)
    }

    /// Shows the frame of a loop at once.
    mutating func show(_ loop: Range<Double>) {
        self.loop = loop
        loopOpacity = 1
    }
}
