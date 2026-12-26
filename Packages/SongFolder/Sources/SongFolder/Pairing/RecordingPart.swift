/// What a recording of a song holds.
public enum RecordingPart: Sendable {
    /// The song, which can have its drums in it.
    case band
    /// Only the drums.
    case drums
}
