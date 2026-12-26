/// How much of the song repeats.
public enum PracticeStage: String, CaseIterable, Codable, Sendable {
    /// The bars that the drummer marked.
    case bars

    /// A single fill with the chosen bars around it.
    case fill

    /// A whole section.
    case section

    /// The whole song.
    case song
}
