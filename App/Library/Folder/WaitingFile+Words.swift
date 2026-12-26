import SongFolder

extension WaitingFile {
    /// Says why the file is not in the library.
    var words: String {
        switch reason {
        case .deleted:
            "You deleted its song"

        case .loading:
            "On its way to this iPhone"

        case .noRecording:
            "Its recording is missing"

        case .noScore:
            "Its MIDI file is missing"

        case .older:
            "The song had a newer file for this part"

        case .refused:
            "The app cannot read this file"

        case .surplus:
            "The song has another file for this part"
        }
    }
}
