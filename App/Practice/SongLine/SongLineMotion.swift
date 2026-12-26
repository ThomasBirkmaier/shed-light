import Foundation

/// The moving parts of the line of the song: they glide to a new place, so that the eye can follow.
///
/// All times in the song are sixteenth notes from its start.
struct SongLineMotion: Equatable {
    /// The time in seconds in which the largest part of a way is done.
    private static let timeConstant: Double = 0.07
    /// The time in seconds in which the frame of the loop appears or disappears.
    private static let fadeTime: Double = 0.14
    /// The distance in points below which something has arrived.
    private static let smallestWay: Double = 0.3
    /// How much wider than the loop its frame starts at each side.
    private static let startReach: Double = 8

    /// The time at the left edge of the line as soon as nothing glides.
    private var goal: Double
    /// How far the line still is from there.
    private var gap: Double = 0
    /// The bars in the frame of the loop, or nothing without a frame.
    private(set) var loop: Range<Double>?
    /// How much of the frame of the loop is there, from 0 to 1.
    private(set) var loopOpacity: Double

    /// The time at the left edge of the line.
    var start: Double { goal + gap }

    /// Puts everything at its place at once.
    init(at start: Double, loop: Range<Double>?) {
        goal = start
        self.loop = loop
        loopOpacity = loop == nil ? 0 : 1
    }

    /// Moves a value by a share of its way, or to its end if that is near.
    private static func step(from value: Double, to end: Double, share: Double, reach: Double) -> Double {
        abs(end - value) <= reach ? end : value + (end - value) * share
    }

    /// Moves the line with the music or with a finger; a way to another part of the song goes on.
    mutating func move(to start: Double) {
        goal = start
    }

    /// Lets the line glide to another part of the song.
    mutating func glide(to start: Double) {
        gap += goal - start
        goal = start
    }

    /// Moves everything on that glides.
    ///
    /// - Parameters:
    ///   - bars: The bars that repeat, or nothing if the whole song does.
    ///   - scale: The width of a sixteenth note in points.
    ///   - time: The time since the last step in seconds.
    mutating func settle(loop bars: Range<Double>?, scale: Double, after time: TimeInterval) {
        let share: Double = 1 - exp(-time / Self.timeConstant)
        let reach: Double = Self.smallestWay / scale
        gap = Self.step(from: gap, to: 0, share: share, reach: reach)
        guard let bars: Range<Double> else {
            loopOpacity = max(0, loopOpacity - time / Self.fadeTime)
            if loopOpacity == 0 {
                loop = nil
            }
            return
        }
        let old: Range<Double> =
            loop ?? bars.lowerBound - Self.startReach..<bars.upperBound + Self.startReach
        let first: Double = Self.step(from: old.lowerBound, to: bars.lowerBound, share: share, reach: reach)
        let last: Double = Self.step(from: old.upperBound, to: bars.upperBound, share: share, reach: reach)
        loop = min(first, last)..<max(first, last)
        loopOpacity = min(1, loopOpacity + time / Self.fadeTime)
    }
}
