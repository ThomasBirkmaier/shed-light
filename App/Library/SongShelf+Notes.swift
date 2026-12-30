import PracticeCore
import SongFolder

/// What the MIDI files of the songs tell about them, and the drum maps that the app reads them with.
extension SongShelf {
    /// Counts the strokes on each key in the MIDI file of a song.
    func strokes(of id: LibrarySong.ID) async throws -> [UInt8: Int] {
        let song: Song = try await SongReader.read(
            try files(of: id).midi,
            duration: nil,
            drumMap: try record(of: id).drumMap ?? library.drumMap,
            record: .new
        )
        return song.score.source.keys
    }

    /// Draws the cover of a song from its notes.
    func cover(of id: LibrarySong.ID) async throws -> SongCover {
        try await SongReader.cover(
            of: try files(of: id).midi,
            drumMap: try record(of: id).drumMap ?? library.drumMap
        )
    }

    /// Lets a song use a drum map of its own, or the one for all songs again.
    func setDrumMap(_ map: DrumMap?, of id: LibrarySong.ID) throws {
        try change(id) { record in
            record.drumMap = map
            // The song follows the folder no more, because this is not a change of the drum map from there.
            record.folderDrumMap = nil
        }
    }

    /// Gives a key another drum in the drum map that a song has now, which can come from the folder of the app.
    func setDrum(_ drum: DrumInstrument?, toKey key: UInt8, of id: LibrarySong.ID) throws {
        try change(id) { record in record.drumMap = record.drumMap?.assigning(drum, toKey: key) }
    }
}
