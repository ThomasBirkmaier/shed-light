/// What a file in the folder is for its song.
public enum SongPart: String, Codable, CodingKeyRepresentable, Sendable {
    /// The recording of the song, which can have its drums in it.
    case band
    /// The recording of the drums alone.
    case drums
    /// The MIDI file.
    case score

    /// All parts, with the one that a drummer looks for first at the top.
    public static let inOrder: [Self] = [.band, .drums, .score]

    /// Returns the part that a recording holds.
    init(_ part: RecordingPart) {
        switch part {
        case .band:
            self = .band

        case .drums:
            self = .drums
        }
    }
}
