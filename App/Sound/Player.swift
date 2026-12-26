import Foundation
import PracticeCore

/// Plays the rounds of a practice session.
///
/// Every time is a number of seconds on the clock of the display, which also tells when a frame appears.
protocol Player: AnyObject {
    /// Plays a round at once, with its count-in, from the place at which it starts.
    func play(_ round: Round)

    /// Goes on at the place that plays, within the stretches of another round and without a count-in.
    ///
    /// If the place is not part of the round, the player starts it from its start.
    func move(to round: Round)

    /// Tells which round follows the current one without a gap; without one, the player stops then.
    func setNextRound(_ round: Round?)

    /// Goes on at the same place with the tempo of another round.
    func update(_ round: Round)

    /// Changes what the click counts.
    func setClick(_ click: ClickGrid)

    /// Stops at once.
    func stop()

    /// Tells what the drummer hears at a time that is near to the current one.
    func moment(at time: TimeInterval) -> Moment
}
