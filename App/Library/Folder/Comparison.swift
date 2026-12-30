import SongFolder

/// A recording and the MIDI files that the app looks for in it.
struct Comparison: Hashable, Codable {
    /// The recording.
    let recording: FolderFile
    /// The MIDI files.
    let scores: [FolderFile]
}
