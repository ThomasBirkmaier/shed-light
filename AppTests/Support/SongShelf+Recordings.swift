import PracticeCore

@testable import ShedLight

extension SongShelf {
    /// Reads the recordings that a song has now.
    func recordings(of song: LibrarySong.ID) async throws -> SongRecordings {
        try await .read(from: files(of: song).recordingFiles)
    }
}
