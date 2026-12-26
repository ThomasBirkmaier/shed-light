/// What the player must do after the session handled an action.
///
/// Whatever it is, the next round can be another one afterwards.
public enum PlaybackEffect: Hashable, Sendable {
    /// Go on playing, or stay silent.
    case nothing

    /// Play the round of the session from its start now.
    case restart

    /// Stop playing.
    case stop

    /// Go on at the same place with the tempo and the drums of the round and the audible notes of the session.
    case update
}
