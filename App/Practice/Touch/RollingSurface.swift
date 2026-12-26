import Foundation
import PracticeCore

/// A picture of the song that a finger moves to the side, and that rolls on when the finger leaves it.
///
/// In the whole song, this moves the place that plays. In a loop, the drummer only looks around.
protocol RollingSurface: FingerSurface {
    /// The way on which the picture rolls, or nothing if it stands.
    var roll: NotesRoll? { get set }
    /// The time to which a finger moved the song, in sixteenth notes from its start, or nothing if none did.
    var scrubbedPlace: Double? { get set }
    /// The end of the song in sixteenth notes from its start.
    var songEnd: Double { get }
    /// The time at the left edge of the picture in sixteenth notes from the start of the song.
    var leftTime: Double { get }

    /// Moves the picture to the right, or to the left if the way is negative.
    ///
    /// - Parameter way: The way in points.
    func shift(by way: Double)
}

extension RollingSurface {
    /// The last time to which a finger moves the song.
    private var lastPlace: Double { max(0, songEnd - NotesRoll.endSpace) }

    /// Moves the place that plays.
    ///
    /// - Parameters:
    ///   - place: The time that plays, in sixteenth notes from the start of the song.
    ///   - time: How far to go forward, or back if it is negative.
    func scrub(from place: Double, by time: Double) {
        let next: Double = ((scrubbedPlace ?? place) + time).clamped(to: 0...lastPlace)
        scrubbedPlace = next
        send(.scrub(Position(sixteenths: next)))
    }

    /// Lets the picture roll on until it stands or reaches an end of the song.
    func rollOn(for time: TimeInterval) {
        guard var next: NotesRoll = roll else {
            return
        }
        let old: Double = leftTime
        shift(by: next.roll(for: time))
        roll = next
        let isAtEnd: Bool =
            scrubbedPlace.map { place in place <= 0 || place >= lastPlace } ?? (leftTime == old)
        if next.isOver || isAtEnd {
            roll = nil
            endScrub()
        }
    }

    /// Forgets the way of the finger if something else on the screen ended it, such as the button that starts the song.
    func forgetScrub(unless isScrubbed: Bool) {
        if scrubbedPlace != nil, !isScrubbed {
            scrubbedPlace = nil
            roll = nil
        }
    }

    /// Lets the song go on at the place to which a finger moved it.
    func endScrub() {
        if scrubbedPlace != nil {
            scrubbedPlace = nil
            send(.endScrub)
        }
    }
}
