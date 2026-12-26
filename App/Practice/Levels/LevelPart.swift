/// A part of the sound whose loudness the drummer changes.
enum LevelPart: String {
    /// The click.
    case click = "Click"
    /// The drums in a recording of their own.
    case drums = "Drums"
    /// The song.
    case song = "Song"

    /// The loudness of the part in the settings.
    var level: WritableKeyPath<SoundSettings, SoundLevel> {
        switch self {
        case .click:
            \.click

        case .drums:
            \.drums

        case .song:
            \.band
        }
    }

    /// Returns the parts of a song in the order in which they stand on the screen.
    ///
    /// - Parameter hasDrums: Whether the drums have a recording of their own; else nothing could change their loudness.
    /// - Returns: The parts; the click is the last one, because the way to its settings stands beside it.
    static func all(hasDrums: Bool) -> [Self] {
        hasDrums ? [.song, .drums, .click] : [.song, .click]
    }
}
