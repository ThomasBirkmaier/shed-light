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
    ///
    /// - Parameters:
    ///   - round: The round.
    ///   - next: The round that follows it without a gap, or nothing if the player stops then.
    func move(to round: Round, next: Round?)

    /// Tells which round follows the current one without a gap; without one, the player stops then.
    func setNextRound(_ round: Round?)

    /// Goes on at the same place with the tempo of another round.
    func update(_ round: Round)

    /// Changes what the click counts.
    func setClick(_ click: ClickGrid)

    /// Moves the recordings against the song, also while they play.
    ///
    /// - Parameter offset: The second of the recordings at which the song starts.
    func setOffset(_ offset: Double)

    /// Changes how much louder both recordings of the song play, also while they play.
    ///
    /// - Parameter gain: The gain in decibels.
    func setGain(_ gain: Double)

    /// Stops, and takes the same song with other bars before its notes; the recordings stay.
    ///
    /// - Parameters:
    ///   - song: The song.
    ///   - click: What the click counts.
    func replaceSong(with song: Song, click: ClickGrid)

    /// Stops at once.
    func stop()

    /// Tells what the drummer hears at a time that is near to the current one.
    func moment(at time: TimeInterval) -> Moment
}
