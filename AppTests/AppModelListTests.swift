import Foundation
import PracticeCore
import Testing

@testable import ShedLight

/// Checks what a visit of the library does to a song that the drummer opened from a playlist.
@Suite("Library and playlist")
struct AppModelListTests {
    /// The files of the test.
    private let folder: WorkFolder
    /// An app whose first song is open from the playlist.
    private let app: AppModel
    /// The two songs of the playlist.
    private let songs: [LibrarySong.ID]
    /// The playlist.
    private let playlist: Gig.ID

    /// Takes two songs into the library and opens the first one from a playlist.
    init() async throws {
        folder = try WorkFolder()
        app = AppModel(store: FileStore(folder: folder.url.appending(path: "Store")))
        await app.start()
        for name: String in ["First", "Second"] {
            await app.receive([try folder.write(MIDIFile.bytes(bars: 8, keys: []), to: "\(name).mid")])
            await app.takeSongs()
        }
        let imported: [LibrarySong.ID] = app.shelf?.library.songs.map(\.id) ?? []
        songs = imported
        let new: Gig.ID = try #require(app.addPlaylist(named: "Playlist"))
        playlist = new
        app.changeLibrary { library in library.setSongs(imported, of: new) }
        await app.pick(imported.first, from: .playlist(new))
    }

    @Test("[SR-3f77c2/AK-k3sr] opens another song that the drummer looks at, in silence and without its list")
    func opensOtherSongOfPage() async throws {
        let other: LibrarySong.ID = try #require(songs.last)
        let played: PracticeModel = try #require(app.practice)
        played.send(.togglePlayback)
        app.isLibraryOpen = true
        app.libraryPages = [.song(other)]

        await app.openBehindLibrary(other)

        #expect(!played.session.isPlaying)
        #expect(app.practice?.session.isPlaying == false)
        #expect(app.settings.openSong == other)
        #expect(app.settings.openList == nil)
        #expect(app.isLibraryOpen)
    }

    @Test("[SR-0b4618/AK-rqtz] shows the list again from which the drummer opened a song")
    func comesBackToList() async {
        app.isLibraryOpen = true
        app.libraryPages = [.playlist(playlist)]

        await app.pick(songs.last, from: .playlist(playlist))
        #expect(!app.isLibraryOpen)
        app.isLibraryOpen = true

        #expect(app.settings.openSong == songs.last)
        #expect(app.libraryPages == [.playlist(playlist)])
    }

    @Test("[SR-59e853/AK-nkvz] counts in before the next song of the playlist")
    func countsInNextSong() async {
        app.practice?.set(\.countInBars, to: 1)

        await app.playNext()

        #expect(app.settings.openSong == songs.last)
        #expect(app.practice?.session.isPlaying == true)
        #expect(app.practice?.session.round.countInBeats == 4)
        app.practice?.stop()
    }
}
