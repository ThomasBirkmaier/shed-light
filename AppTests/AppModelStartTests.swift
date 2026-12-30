import Foundation
import PracticeCore
import SongFolder
import Testing

@testable import ShedLight

/// Checks what the drummer sees after a start of the app, also when it cannot read what it stored.
@Suite("Start")
struct AppModelStartTests {
    /// The files of the test.
    private let folder: WorkFolder
    /// Keeps what the app saves.
    private let store: FileStore

    /// Prepares an app without any data.
    init() throws {
        folder = try WorkFolder()
        store = FileStore(folder: folder.url.appending(path: "Store"))
    }

    @Test("[SR-3f77c2/AK-sb5c] shows the notes of its own song after the installation")
    func opensOwnSong() async {
        let app: AppModel = .init(store: store)

        await app.start()

        #expect(app.practice?.title == DemoSong.title)
        #expect(app.settings.openSong == nil)
        #expect(!app.isLibraryOpen)
        #expect(app.problem == nil)
    }

    @Test("[SR-3f77c2/AK-c68n] shows its own song if it cannot read the last one, and says why")
    func opensOwnSongInstead() async throws {
        let first: AppModel = .init(store: store)
        await first.start()
        await first.receive([try folder.write(MIDIFile.bytes(bars: 8, keys: []), to: "Song.mid")])
        await first.takeSongs()
        let song: LibrarySong.ID = try #require(first.settings.openSong)
        let score: URL = try #require(try first.shelf?.files(of: song).midi)
        try Data([1]).write(to: score)

        let app: AppModel = .init(store: store)
        await app.start()

        #expect(app.practice?.title == DemoSong.title)
        #expect(app.settings.openSong == nil)
        #expect(!app.isLibraryOpen)
        #expect(app.problem?.title == "The song could not be opened")
    }

    @Test("[SR-34f17a/AK-z0f4] says that it cannot use its folder if it cannot read what it took from there")
    func leavesUnusableMemory() async throws {
        let noise: [UInt8] = [1, 2, 3]
        let memory: URL = try folder.write(noise, to: "Store/folder.json")

        let app: AppModel = .init(store: store)
        await app.start()

        // Without a keeper, nothing comes from the folder.
        #expect(app.keeper == nil)
        #expect(app.problem?.title == "ShedLight cannot use its folder in iCloud Drive")
        #expect(app.practice?.title == DemoSong.title)
        #expect(try [UInt8](Data(contentsOf: memory)) == noise)
    }
}
