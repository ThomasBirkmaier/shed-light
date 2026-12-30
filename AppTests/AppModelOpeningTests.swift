import Foundation
import PracticeCore
import SongFolder
import Testing

@testable import ShedLight

/// Checks which songs the app opens after an import, and what the drummer can do with one before and after its sound
/// is ready.
@Suite("Opening")
struct AppModelOpeningTests {
    /// The files of the test.
    private let folder: WorkFolder
    /// Keeps what the app saves.
    private let store: FileStore

    /// Prepares an app without any data.
    init() throws {
        folder = try WorkFolder()
        store = FileStore(folder: folder.url.appending(path: "Store"))
    }

    @Test(
        "[SR-6f5b71/AK-q63d] [SR-00f6b0/AK-w34t] opens a song and measures the delay before its sound is ready",
        .timeLimit(.minutes(1))
    )
    func opensSongFirst() async throws {
        let first: AppModel = .init(store: store)
        await first.start()
        let files: URL = try folder.writeSong("Song", lateBy: 0)
        await first.receive([files.appendingPathExtension("mid"), files.appendingPathExtension("wav")])
        await first.takeSongs()
        let song: LibrarySong.ID = try #require(first.settings.openSong)
        let place: URL = try #require(try first.shelf?.files(of: song).audio)
        let recording: Data = try .init(contentsOf: place)
        // The app cannot read this recording, so its sound does not get ready before the test looks.
        try Data().write(to: place)

        let app: AppModel = .init(store: store)
        await app.start()
        let practice: PracticeModel = try #require(app.practice)
        #expect(practice.title == "Song")
        practice.send(.loopBars(2..<4))
        practice.send(.stepTempo(-4))
        let sync: SyncModel = try #require(app.makeSync())
        sync.tap(at: 0)
        #expect(sync.isRunning)
        sync.stop()
        while app.problem == nil {
            try await Task.sleep(for: .milliseconds(1))
        }
        #expect(app.problem?.title == "The sound of the song could not be loaded")
        #expect(!practice.hasSound)

        try recording.write(to: place)
        practice.send(.togglePlayback)
        while !practice.hasSound {
            try await Task.sleep(for: .milliseconds(1))
        }
        #expect(app.practice === practice)
        #expect(practice.session.isPlaying)
        #expect(practice.session.loopBars == 2..<4)
        #expect(practice.session.tempoRatio < 1)
        practice.stop()
    }

    @Test("[SR-6c4176/AK-xq55] takes the songs that are ready without the one with a damaged file")
    func takesReadySongs() async throws {
        let app: AppModel = .init(store: store)
        await app.start()
        let score: [UInt8] = MIDIFile.bytes(bars: 8, keys: [])
        await app.receive([
            try folder.write(score, to: "Alpha.mid"), try folder.write([1, 2, 3], to: "Beta.mid"),
            try folder.write(score, to: "Gamma.mid")
        ])
        #expect(app.tray?.drafts.count == 3)

        await app.takeSongs()

        #expect(app.shelf?.library.songs.map(\.title) == ["Alpha", "Gamma"])
        #expect(app.practice?.title == "Alpha")
    }

    @Test("[SR-0e0108/AK-bw1q] shows the recording of the drums against the notes, or else that of the song")
    func showsDrumRecording() async throws {
        let app: AppModel = .init(store: store)
        await app.start()
        let files: PartFiles = try folder.writeParts()
        await app.receive([files.score, files.drums, files.band])
        await app.takeSongs()
        let song: LibrarySong.ID = try #require(app.settings.openSong)
        let match: MatchModel = .init(try #require(app.practice))
        // Between two hits, only the band sounds.
        let pause: Range<Double> = 0.2..<0.4

        await app.listen(to: song, for: match)
        #expect(match.outline?.loudness(in: pause) == 0)

        await app.removeDrumRecording(of: song)
        await app.listen(to: song, for: match)
        #expect(try #require(match.outline).loudness(in: pause) > 0)
    }
}
