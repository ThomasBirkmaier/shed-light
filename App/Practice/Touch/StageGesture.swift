import Foundation
import PracticeCore

/// Something that a drummer does with a finger on a picture of the song or with a pedal.
enum StageGesture: Equatable {
    /// Takes back what the finger showed.
    case cancel

    /// Goes on exactly at the place to which the finger moved the song.
    case endScrub

    /// Shows bars, given by their indices, as the loop while a finger at a place marks them.
    case mark(Range<Int>, finger: CGPoint)

    /// Does something at once, or does what the finger showed.
    case perform(PracticeAction)

    /// Shows what an action would do, as long as the finger stays there; a place asks for the number of bars there.
    case preview(PracticeAction, finger: CGPoint?)

    /// Moves through the song while the finger moves.
    case scrub(Position)

    /// Starts or stops the song, or starts it from its beginning if it follows another tap at once.
    case tap(time: TimeInterval)

    /// Lets go of the loop, or repeats the bars again that repeated before.
    case toggleLoop

    /// Keeps how many times larger than usual the drummer wants the notes of the whole song.
    case zoom(Double)

    /// Returns the gesture with the place of its finger in other coordinates.
    func moved(by convert: (CGPoint) -> CGPoint) -> Self {
        switch self {
        case .mark(let bars, let point):
            .mark(bars, finger: convert(point))

        case .preview(let action, let point):
            .preview(action, finger: point.map(convert))

        case .cancel, .endScrub, .perform, .scrub, .tap, .toggleLoop, .zoom:
            self
        }
    }
}
