import PracticeCore

/// What the app reads in the files of a song.
nonisolated struct SongReading: Sendable {
    /// The song.
    let song: Song
    /// How the recording lies to the MIDI file, or nothing for a song without a recording.
    let alignment: AudioAlignment?
}
