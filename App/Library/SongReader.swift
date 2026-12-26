import Foundation
import PracticeCore

/// Reads songs away from the main thread, so that the app stays quick.
nonisolated enum SongReader {
    /// Reads new files of a song and finds the place of the MIDI file in the recording.
    ///
    /// - Parameters:
    ///   - midi: The MIDI file.
    ///   - recording: What the app heard in the recording, or nothing for a song without one.
    ///   - drumMap: The drum of each key.
    ///   - last: The place that the MIDI file had before; the drummer can have set it.
    /// - Returns: The song and how sure its place is.
    /// - Throws: The reason why the MIDI file cannot become a song.
    @concurrent
    static func read(
        _ midi: URL,
        recording: RecordingAnalysis?,
        drumMap: DrumMap,
        after last: SongPlacement
    ) async throws -> SongReading {
        let file: Score = try score(in: midi, drumMap: drumMap)
        let duration: Double? = recording?.duration
        let song: Song = .init(
            file: file, placement: .unmeasured, audioDuration: duration, edits: .unchanged
        )
        let alignment: AudioAlignment? = recording.map { heard in .measure(song, against: heard.onsets) }
        let placement: SongPlacement =
            alignment.map { found in SongPlacement(of: found, for: song, after: last) } ?? last
        return SongReading(
            song: Song(file: file, placement: placement, audioDuration: duration, edits: .unchanged),
            alignment: alignment
        )
    }

    /// Reads a song of the library with the changes of the drummer.
    ///
    /// - Parameters:
    ///   - midi: The MIDI file.
    ///   - duration: The length of the recording in seconds, or nothing for a song without one.
    ///   - drumMap: The drum of each key.
    ///   - record: The changes of the drummer and the place of the MIDI file in the recording.
    /// - Returns: The song.
    /// - Throws: The reason why the MIDI file cannot become a song.
    @concurrent
    static func read(
        _ midi: URL,
        duration: Double?,
        drumMap: DrumMap,
        record: SongRecord
    ) async throws -> Song {
        Song(
            file: try score(in: midi, drumMap: drumMap),
            placement: record.placement,
            audioDuration: duration,
            edits: record.edits
        )
    }

    /// Draws the cover of a song from its MIDI file.
    ///
    /// - Parameters:
    ///   - midi: The MIDI file.
    ///   - drumMap: The drum of each key.
    /// - Returns: The cover.
    /// - Throws: The reason why the MIDI file cannot become a song.
    @concurrent
    static func cover(of midi: URL, drumMap: DrumMap) async throws -> SongCover {
        SongCover(
            Song(
                file: try score(in: midi, drumMap: drumMap),
                placement: .unmeasured,
                audioDuration: nil,
                edits: .unchanged
            )
        )
    }

    /// Reads a MIDI file.
    private static func score(in midi: URL, drumMap: DrumMap) throws -> Score {
        try MIDIImporter(drumMap: drumMap).score(from: Array(Data(contentsOf: midi)))
    }
}
