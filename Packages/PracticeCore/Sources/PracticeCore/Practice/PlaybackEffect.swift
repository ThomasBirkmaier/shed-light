/// What the player must do after the session handled an action.
///
/// Whatever it is, the next round can be another one afterwards. If the song has other notes than before, the player
/// must take them first.
public enum PlaybackEffect: Hashable, Sendable {
    /// Go on at the same place, now within the stretches of the session's round; if the player still counts in, count
    /// on.
    case move

    /// Go on playing, or stay silent.
    case nothing

    /// Play the round of the session now, from the place at which it starts.
    case restart

    /// Stop playing; after the end of a round, the song is over.
    case stop

    /// Go on at the same place with the tempo of the session's round.
    case update
}
