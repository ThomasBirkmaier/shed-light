/// Whether the app plays the drums along.
public enum DrumPlayback: String, CaseIterable, Codable, Sendable {
    /// One round with drums, the next one without.
    case alternating

    /// Drums in every round.
    case always

    /// No drums.
    case never
}
