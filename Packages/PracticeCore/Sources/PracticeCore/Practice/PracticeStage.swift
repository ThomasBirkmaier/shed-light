/// How much of the song the drummer practises at once, from the least to the most.
public enum PracticeStage: String, CaseIterable, Codable, Sendable {
    /// A single fill or transition with the chosen bars around it, or a loop of the drummer as it is.
    case fill

    /// The same place within the bars around it.
    case riff

    /// A whole section.
    case section

    /// The whole song.
    case song

    /// The next stage with more of the song, or nothing for the whole song.
    public var wider: Self? {
        switch self {
        case .fill:
            .riff

        case .riff:
            .section

        case .section:
            .song

        case .song:
            nil
        }
    }

    /// The next stage with less of the song, or nothing for a single place.
    public var narrower: Self? {
        switch self {
        case .fill:
            nil

        case .riff:
            .fill

        case .section:
            .riff

        case .song:
            .section
        }
    }

    /// Tells whether the stage practises a single place of the list.
    var needsSpot: Bool { self == .fill || self == .riff }
}
