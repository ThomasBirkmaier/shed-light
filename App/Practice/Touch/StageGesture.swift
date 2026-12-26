import Foundation
import PracticeCore

/// Something that a drummer does with a finger on a picture of the song or with a pedal.
enum StageGesture: Equatable {
    /// Takes back what the finger showed.
    case cancel

    /// Goes on exactly at the place to which the finger moved the song.
    case endScrub

    /// Shows the bars that an action makes repeat while a finger at a place marks them.
    case mark(PracticeAction, finger: CGPoint)

    /// Does something at once, or does what the finger showed.
    case perform(PracticeAction)

    /// Moves through the song while the finger moves.
    case scrub(Position)

    /// Starts or stops the song, or starts it from its beginning if it follows another tap at once.
    case tap(time: TimeInterval)

    /// Keeps how many times larger than usual the drummer wants the notes of the whole song.
    case zoom(Double)

    /// Returns the gesture with the place of its finger in other coordinates.
    func moved(by convert: (CGPoint) -> CGPoint) -> Self {
        switch self {
        case .mark(let action, let point):
            .mark(action, finger: convert(point))

        case .cancel, .endScrub, .perform, .scrub, .tap, .zoom:
            self
        }
    }
}
