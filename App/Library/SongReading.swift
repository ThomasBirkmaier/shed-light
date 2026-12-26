import PracticeCore

/// What the app reads in the files of a song.
nonisolated struct SongReading: Sendable {
    /// The song, with the bars that its recording has before the MIDI file.
    let song: Song
    /// Where the MIDI file starts in the recording, or nothing for a song without a recording.
    let alignment: AudioAlignment?
}
