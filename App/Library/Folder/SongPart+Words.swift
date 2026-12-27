import SongFolder

extension SongPart {
    /// Says what a file is for its song.
    var words: String {
        switch self {
        case .band:
            "recording"

        case .drums:
            "drum recording"

        case .score:
            "MIDI file"
        }
    }
}
