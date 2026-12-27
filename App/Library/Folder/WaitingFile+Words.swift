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
            "No matching recording"

        case .noScore:
            "No matching MIDI file"

        case .older:
            "The song has a newer file for this part"

        case .refused:
            "The app cannot read this file"

        case .surplus:
            "The song has another file for this part"
        }
    }
}
