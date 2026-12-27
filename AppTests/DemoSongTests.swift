import Foundation
import PracticeCore
import Testing

@testable import ShedLight

/// Checks the song that comes with the app.
@Suite("First song")
struct DemoSongTests {
    /// The song before the app has read its recording.
    private let song: Song = .init(
        file: DemoSong.score,
        placement: .unmeasured,
        audioDuration: nil,
        edits: .unchanged
    )

    @Test("[SR-d94bdf/AK-d36y] has a band that ends with the notes")
    func endsTogether() async throws {
        // An audio format can add silence to a recording, and then the band would be late by it.
        let tolerance: TimeInterval = 0.005
        let recordings: SongRecordings = try await .read(from: DemoSong.recordings)

        let duration: TimeInterval = try #require(recordings.duration)

        #expect(abs(duration - song.duration) < tolerance)
        #expect(recordings.drums.duration == .zero)
    }

    @Test("[SR-d94bdf/AK-d36y] keeps its bars with the band")
    func keepsBars() async throws {
        let recordings: SongRecordings = try await .read(from: DemoSong.recordings)
        let whole: Song = .init(
            file: DemoSong.score,
            placement: .unmeasured,
            audioDuration: recordings.duration,
            edits: .unchanged
        )

        #expect(whole.practiceBars == song.practiceBars)
    }
}
