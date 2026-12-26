import SongFolder
import UniformTypeIdentifiers

extension SongPart {
    /// The files that can be this part.
    var type: UTType { self == .score ? .midi : .audio }

    /// What a new recording for this part holds, or nothing for the MIDI file.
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
