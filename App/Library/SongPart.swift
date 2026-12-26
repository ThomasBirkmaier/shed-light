/// What a file is for its song.
nonisolated enum SongPart: String, Codable, CodingKeyRepresentable {
    /// The recording of the song, which can have its drums in it.
    case band
    /// The recording of the drums alone.
    case drums
    /// The MIDI file.
    case score

    /// All parts, with the one that a drummer looks for first at the top.
    static let inOrder: [Self] = [.band, .drums, .score]
}
