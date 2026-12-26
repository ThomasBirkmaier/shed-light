import Foundation
import PracticeCore

/// Plays the rounds of a practice session.
///
/// Every time is a number of seconds on the clock of the display, which also tells when a frame appears.
protocol Player: AnyObject {
    /// Plays a round at once from its start, with its count-in.
    func play(_ round: Round)

    /// Tells which round follows the current one without a gap; without one, the player stops then.
    func setNextRound(_ round: Round?)

    /// Goes on at the same place with the tempo and the drums of another round.
    func update(_ round: Round)

    /// Changes which strokes the drums play along.
    func setNotes(_ notes: [DrumNote])

    /// Changes what the click counts.
    func setClick(_ click: ClickGrid)

    /// Stops at once.
    func stop()

    /// Tells what the drummer hears at a time that is near to the current one.
    func moment(at time: TimeInterval) -> Moment
}
