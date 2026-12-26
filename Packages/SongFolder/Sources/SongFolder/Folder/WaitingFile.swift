/// A file in the folder that is not in the library.
public struct WaitingFile: Hashable, Sendable {
    /// Why the file is not in the library.
    public enum Reason: Hashable, Sendable {
        /// The drummer has deleted its song in the app.
        case deleted
        /// The iPhone is still fetching the file, or another file of the same song.
        case loading
        /// It is a MIDI file without a recording.
        case noRecording
        /// It is a recording without a MIDI file.
        case noScore
        /// Its song took a newer file, which is no longer in the folder.
        case older
        /// The app cannot read the file.
        case refused
        /// Another file holds the same part of the song.
        case surplus

        /// Tells whether the file needs an answer of the drummer.
        var isOpen: Bool { self == .noRecording || self == .noScore || self == .older }
        /// Tells whether the drummer can give the file to a song.
        var isChoosable: Bool { isOpen || self == .surplus }
    }

    /// Where the file is.
    public let place: FilePlace
    /// Why the file is not in the library.
    public let reason: Reason
}
