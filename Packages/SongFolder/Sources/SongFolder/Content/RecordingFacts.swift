/// What the app heard in a recording whose name does not say which song it belongs to.
public struct RecordingFacts: Hashable, Codable, Sendable {
    /// The number of seconds by which two exports of the same song can differ in length.
    private static let tolerance: Double = 0.05

    /// The length in seconds.
    let duration: Double
    /// The title that the recording says about itself, or nothing if it names none.
    let title: String?
    /// The MIDI files whose strokes surely sound in the recording.
    let scores: Set<FolderFile>

    /// Describes a recording.
    ///
    /// - Parameters:
    ///   - duration: The length in seconds.
    ///   - title: The title that the recording says about itself, or nothing if it names none.
    ///   - scores: The MIDI files whose strokes surely sound in the recording.
    public init(duration: Double, title: String?, scores: Set<FolderFile>) {
        self.duration = duration
        self.title = title
        self.scores = scores
    }

    /// Tells whether two recordings can come from the same song: a music program gives all of them the same length and
    /// the same title.
    func isOfSameSong(as other: Self) -> Bool {
        isAsLong(as: other.duration) && (title == nil || other.title == nil || title == other.title)
    }

    /// Tells whether the recording can come from a song with a length in seconds.
    func isAsLong(as other: Double) -> Bool { abs(duration - other) <= Self.tolerance }
}
