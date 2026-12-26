import SongFolder

extension SongPart {
    /// What a recording for this part holds, or nothing for the MIDI file.
    var recording: RecordingPart? {
        switch self {
        case .band:
            .band

        case .drums:
            .drums

        case .score:
            nil
        }
    }
}
