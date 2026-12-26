/// How loud one part of the sound is.
struct SoundLevel: Codable, Equatable {
    /// The loudness from 0 to 1, which comes back after a silence.
    var value: Double
    /// Tells whether the part is silent for now.
    var isMuted: Bool = false

    /// The loudness that the drummer hears, from 0 to 1.
    var heard: Double { isMuted ? 0 : value }
}
