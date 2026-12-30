import Foundation
import PracticeCore
import Testing

@testable import ShedLight

/// Checks what the app says and does when the drummer changes the library or the app cannot read it.
@Suite("App and library")
struct AppModelLibraryTests {
    /// The files of the test.
    private let folder: WorkFolder
    /// Keeps what the app saves.
    private let store: FileStore

    /// Prepares an app without any data.
    init() throws {
        folder = try WorkFolder()
        store = FileStore(folder: folder.url.appending(path: "Store"))
    }

    @Test("[SR-be3d20/AK-y7ps] says that it cannot read the list of the songs, and leaves it as it is")
    func reportsUnreadableList() async throws {
        let list: URL = try folder.write([1, 2, 3], to: "Store/library.json")
        let app: AppModel = .init(store: store)

        await app.start()

        #expect(app.problem?.title == "The library could not be read")
        #expect(try Data(contentsOf: list) == Data([1, 2, 3]))
    }

    @Test("[SR-be3d20/AK-mxsp] says again that it cannot read the list when something should come into it")
    func reportsUnreadableListAgain() async throws {
        _ = try folder.write([1, 2, 3], to: "Store/library.json")
        let song: URL = try folder.write(MIDIFile.bytes(bars: 8, keys: []), to: "Song.mid")
        let app: AppModel = .init(store: store)
        await app.start()
        let problem: Problem = try #require(app.problem)
        #expect(problem.title == "The library could not be read")

        app.problem = nil
        #expect(app.openTray(replacing: nil) == nil)
        #expect(app.problem == problem)

        app.problem = nil
        await app.receive([song])
        #expect(app.problem == problem)

        app.problem = nil
        #expect(app.addPlaylist(named: "Playlist") == nil)
        #expect(app.problem == problem)
    }

    @Test("[SR-3f77c2/AK-g70r] stops the open song that the drummer deletes, and opens the one of the app")
    func replacesDeletedSong() async throws {
        let app: AppModel = .init(store: store)
        await app.start()
        await app.receive([try folder.write(MIDIFile.bytes(bars: 8, keys: []), to: "Song.mid")])
        await app.takeSongs()
        let deleted: PracticeModel = try #require(app.practice)
        #expect(deleted.title == "Song")
        deleted.send(.togglePlayback)
        #expect(deleted.session.isPlaying)

        await app.remove(try #require(app.settings.openSong))

        #expect(!deleted.session.isPlaying)
        #expect(app.practice?.title == DemoSong.title)
        #expect(app.practice?.session.isPlaying == false)
        #expect(app.shelf?.library.songs.isEmpty == true)
    }

    @Test("[SR-d5da82/AK-wt88] tells that another album has the name that the drummer gives to one")
    func refusesUsedAlbumName() async throws {
        let app: AppModel = .init(store: store)
        await app.start()
        app.changeLibrary { library in
            for name: String in ["One", "Two"] {
                _ = library.album(named: name)
            }
        }
        let second: Album = try #require(app.shelf?.library.albums.last)

        app.renameAlbum(second.id, to: "One")

        #expect(app.problem?.message == "Another album is already named “One”.")
        #expect(app.shelf?.library.albums.map(\.name) == ["One", "Two"])
    }
}
