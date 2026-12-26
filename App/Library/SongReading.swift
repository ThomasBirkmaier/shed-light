import PracticeCore

/// What the app reads in the files of a song.
nonisolated struct SongReading: Sendable {
    /// The song, with the bars that its recording has before the MIDI file.
    let song: Song
    /// Where the MIDI file starts in the recording, or nothing for a song without a recording.
    let alignment: AudioAlignment?
    /// The song without these bars, as the app compared it with the recording.
    private let compared: Song
    /// The place that the MIDI file had before.
    private let last: SongPlacement

    /// Finds the place of a MIDI file that the app has compared with the recording.
    ///
    /// - Parameters:
    ///   - compared: The song of the MIDI file, without a place in the recording.
    ///   - alignment: The result, or nothing for a song without a recording.
    ///   - last: The place that the MIDI file had before; the drummer can have set it.
    init(of compared: Song, alignment: AudioAlignment?, after last: SongPlacement) {
        self.compared = compared
        self.alignment = alignment
        self.last = last
        let placement: SongPlacement =
            alignment.map { found in SongPlacement(of: found, for: compared, after: last) } ?? last
        song = Song(
            file: compared.score,
            placement: placement,
            audioDuration: compared.audioDuration,
            edits: .unchanged
        )
    }

    /// Returns the same files after the place that the MIDI file has now, because the drummer can have moved it since
    /// the app read them.
    func after(_ now: SongPlacement) -> Self {
        now == last ? self : Self(of: compared, alignment: alignment, after: now)
    }
}
