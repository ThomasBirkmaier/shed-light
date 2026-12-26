import Foundation
import PracticeCore

/// Reads songs away from the main thread, so that the app stays quick.
nonisolated enum SongReader {
    /// Reads a song for the first time and finds out how its recording lies to the MIDI file.
    ///
    /// - Parameters:
    ///   - midi: The MIDI file.
    ///   - recording: What the app heard in the recording, or nothing for a song without one.
    ///   - drumMap: The drum of each key.
    /// - Returns: The song and the place of its recording.
    /// - Throws: The reason why the MIDI file cannot become a song.
    @concurrent
    static func read(
        _ midi: URL,
        recording: RecordingAnalysis?,
        drumMap: DrumMap
    ) async throws -> SongReading {
        let song: Song = .init(
            score: try score(in: midi, drumMap: drumMap),
            audioDuration: recording?.duration,
            edits: .unchanged
        )
        return SongReading(
            song: song,
            alignment: recording.map { heard in AudioAlignment.measure(song, against: heard.onsets) }
        )
    }

    /// Reads a song of the library with the changes of the drummer.
    ///
    /// - Parameters:
    ///   - midi: The MIDI file.
    ///   - duration: The length of the recording in seconds, or nothing for a song without one.
    ///   - drumMap: The drum of each key.
    ///   - edits: The changes of the drummer.
    /// - Returns: The song.
    /// - Throws: The reason why the MIDI file cannot become a song.
    @concurrent
    static func read(
        _ midi: URL,
        duration: Double?,
        drumMap: DrumMap,
        edits: SongEdits
    ) async throws -> Song {
        Song(score: try score(in: midi, drumMap: drumMap), audioDuration: duration, edits: edits)
    }

    /// Reads a MIDI file.
    private static func score(in midi: URL, drumMap: DrumMap) throws -> Score {
        try MIDIImporter(drumMap: drumMap).score(from: Array(Data(contentsOf: midi)))
    }
}
