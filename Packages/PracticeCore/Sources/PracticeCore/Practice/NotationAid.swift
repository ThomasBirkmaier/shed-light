/// How much help the notes give while the drummer learns the structure of a song.
public enum NotationAid: String, CaseIterable, Codable, Sendable {
    /// Every note shows.
    case everything

    /// Only the notes of the fills show.
    case fills

    /// No note shows, and the drums play only in the first bar of each section.
    case memory

    /// Only the sections and their bars show.
    case structure
}
