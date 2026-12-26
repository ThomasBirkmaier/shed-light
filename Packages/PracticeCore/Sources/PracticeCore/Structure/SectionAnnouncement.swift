/// How the click announces the next section.
public enum SectionAnnouncement: Hashable, Codable, Sendable {
    /// The click follows the bars of the MIDI file, so a row of single quarter notes sounds like a row of ones.
    case asWritten

    /// The click follows the practice bars and marks this number of them before each new section.
    case lastBars(Int)

    /// The click follows the practice bars and announces nothing.
    case silent
}
