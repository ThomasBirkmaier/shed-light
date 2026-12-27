import SongFolder

extension SongPart {
    /// Says what a file is for its song.
    var words: String {
        switch self {
        case .band:
            "Recording"

        case .drums:
            "Drum recording"

        case .score:
            "MIDI file"
        }
    }
}
