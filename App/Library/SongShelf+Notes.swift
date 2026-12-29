import PracticeCore
import SongFolder

/// What the MIDI files of the songs tell about them.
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
}
