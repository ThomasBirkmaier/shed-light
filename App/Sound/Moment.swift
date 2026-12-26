import PracticeCore

/// What a drummer hears at one point in time.
struct Moment: Equatable {
    /// What the player does.
    enum Phase: Equatable {
        /// It counts in before a round.
        case countIn(CountIn)

        /// It plays the song.
        case playing

        /// It has started, but the sound has not reached the drummer yet.
        case starting

        /// It is silent.
        case stopped
    }

    /// What the player does.
    let phase: Phase
    /// The place of the song that sounds, or that sounds first after the count-in.
    let position: Position
    /// The number of rounds that ended since the player started.
    let finishedRounds: Int
    /// The round that sounds, or nothing if none does.
    let round: Round?
}
