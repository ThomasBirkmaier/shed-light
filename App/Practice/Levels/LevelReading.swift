/// A loudness as the drummer reads it, such as `80% Drums`.
struct LevelReading: Equatable {
    /// The full loudness as a number.
    private static let fullLoudness: Double = 100

    /// The number.
    let number: String
    /// The name of the part of the sound.
    let name: String
    /// Tells whether the part is silent, which makes the reading red.
    let isMuted: Bool

    /// Reads the loudness of a part; a silent one keeps its number, because that is what comes back.
    init(of part: LevelPart, at level: SoundLevel) {
        number = String(Int((level.value * Self.fullLoudness).rounded()))
        name = part.rawValue
        isMuted = level.isMuted
    }
}
