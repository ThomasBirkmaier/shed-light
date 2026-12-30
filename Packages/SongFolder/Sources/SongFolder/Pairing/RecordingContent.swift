/// What the app heard in a recording.
enum RecordingContent {
    /// The song without its drums.
    case band
    /// Only the drums.
    case drums
    /// The song with its drums.
    case everything

    /// The part of a song that the recording holds.
    var part: RecordingPart { self == .drums ? .drums : .band }
}
