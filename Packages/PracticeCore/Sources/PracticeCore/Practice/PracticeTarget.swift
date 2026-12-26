/// Something that has a tempo and a progress of its own.
public enum PracticeTarget: Hashable, Codable, Sendable {
    /// A place on its own.
    ///
    /// Fills with nearly the same strokes have targets of their own but share their progress.
    case fill(spot: SpotID)

    /// A place within the bars around it.
    case riff(spot: SpotID)

    /// The section that starts at the given place.
    case section(start: Position)

    /// The whole song.
    case song
}
