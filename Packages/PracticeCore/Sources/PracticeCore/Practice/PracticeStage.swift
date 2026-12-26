/// What repeats in a song.
public enum PracticeStage: CaseIterable, Sendable {
    /// The bars that the drummer marked.
    case marking

    /// The section that the drummer chose.
    case section

    /// Nothing but the whole song.
    case song
}
