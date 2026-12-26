import Foundation
import PracticeCore
import Testing

@testable import ShedLoop

/// Checks how the app starts and how it takes songs into its library.
@Suite("App")
struct AppModelTests {
    /// The files of the test.
    private let folder: WorkFolder
    /// Keeps what the app saves.
    private let store: FileStore

    /// Prepares an app without any data.
    init() throws {
        folder = try WorkFolder()
        store = FileStore(folder: folder.url.appending(path: "Store"))
    }

    /// Starts the app and takes a song into its library.
    private func importSong(_ name: String) async throws -> AppModel {
        let app: AppModel = .init(store: store)
        await app.start()
        await app.receive([try folder.write(MIDIFile.bytes(bars: 8, keys: []), to: "\(name).mid")])
        await app.takeSongs()
        return app
    }

    @Test("[SR-3f77c2/AK-wv90] opens the last song after a new start")
    func opensLastSong() async throws {
        let first: AppModel = try await importSong("Song")
        #expect(first.practice?.title == "Song")
        #expect(!first.isLibraryOpen)

        let second: AppModel = .init(store: store)
        await second.start()

        #expect(second.practice?.title == "Song")
    }

    @Test("[SR-2f549c/AK-d8mv] shows the gestures over the first song until the drummer has seen them")
    func showsHintsOnce() async {
        let first: AppModel = .init(store: store)
        #expect(!first.showsHints)
        await first.start()
        #expect(first.showsHints)

        first.closeHints()
        #expect(!first.showsHints)
        let second: AppModel = .init(store: store)
        await second.start()

        #expect(!second.showsHints)
    }

    @Test("[SR-2f549c/AK-r2hx] shows the gestures again if the drummer asks for them in the settings")
    func showsHintsAgain() async throws {
        let app: AppModel = try await importSong("Song")
        app.closeHints()
        app.isLibraryOpen = true

        app.openHints()

        #expect(app.showsHints)
        #expect(!app.isLibraryOpen)
    }

    @Test("opens the song that the drummer asks for last")
    func opensNewestRequest() async throws {
        let app: AppModel = try await importSong("Song")
        let song: LibrarySong.ID = try #require(app.shelf?.library.songs.first?.id)

        // Both wait in the order in which they are made here, as two taps would.
        let first: Task<Void, Never> = .init { await app.openDemo() }
        let second: Task<Void, Never> = .init { await app.open(song) }
        await first.value
        await second.value

        #expect(app.practice?.title == "Song")
    }

    @Test("[SR-3f77c2/AK-p4xo] lets the open song play on when the drummer picks it again")
    func keepsOpenSong() async throws {
        let app: AppModel = try await importSong("Song")
        let practice: PracticeModel = try #require(app.practice)
        practice.send(.togglePlayback)
        app.isLibraryOpen = true

        await app.pick(app.settings.openSong, from: nil)

        #expect(!app.isLibraryOpen)
        #expect(app.practice === practice)
        #expect(practice.session.isPlaying)
        practice.stop()
    }

    /// Starts the app with a playlist of two songs and opens the first one from there.
    private func openPlaylist() async throws -> (app: AppModel, songs: [LibrarySong.ID]) {
        let app: AppModel = try await importSong("First")
        await app.receive([try folder.write(MIDIFile.bytes(bars: 8, keys: []), to: "Second.mid")])
        await app.takeSongs()
        let songs: [LibrarySong.ID] = app.shelf?.library.songs.map(\.id) ?? []
        let playlist: Gig.ID = try #require(app.addPlaylist(named: "Playlist"))
        app.changeLibrary { library in library.setSongs(songs, of: playlist) }
        await app.pick(songs.first, from: .playlist(playlist))
        return (app, songs)
    }

    @Test(
        "[SR-95bed6/AK-t3wq] plays the next song of the playlist from its start, and stops after the last one"
    )
    func playsPlaylist() async throws {
        let (app, songs): (AppModel, [LibrarySong.ID]) = try await openPlaylist()

        await app.playNext()
        #expect(app.settings.openSong == songs.last)
        #expect(app.practice?.session.isPlaying == true)
        #expect(app.practice?.session.stage == .song)

        app.practice?.stop()
        await app.playNext()
        #expect(app.settings.openSong == songs.last)
        #expect(app.practice?.session.isPlaying == false)

        app.setRepetition(.list)
        await app.playNext()
        #expect(app.settings.openSong == songs.first)
        #expect(app.practice?.session.settings.repetition == .list)
        app.practice?.stop()
    }

    @Test("[SR-c21cc4/AK-x8dn] comes back to the bars that the drummer practiced in a song")
    func keepsPlace() async throws {
        let (app, songs): (AppModel, [LibrarySong.ID]) = try await openPlaylist()
        app.practice?.send(.loopBars(2..<4))
        let left: PracticeSession = try #require(app.practice?.session)

        await app.pick(songs.last, from: nil)
        #expect(app.practice?.session.loopBars != left.loopBars)
        await app.pick(songs.first, from: nil)

        #expect(app.practice?.session == left)
    }

    @Test("does not close the list when new files have come in")
    func keepsListOpen() async throws {
        let app: AppModel = try await importSong("Song")

        await app.receive([try folder.write(MIDIFile.bytes(bars: 8, keys: []), to: "Next.mid")])
        await app.openDemo()

        #expect(app.isLibraryOpen)
        #expect(app.tray?.ready.map(\.title) == ["Next"])
    }

    @Test("[SR-fec05e/AK-jkfh] takes files from another app for the song that waits for a new version")
    func takesFilesForSong() async throws {
        let bars: Int = 12
        let app: AppModel = try await importSong("Song")
        let song: LibrarySong.ID = try #require(app.shelf?.library.songs.first?.id)
        app.isLibraryOpen = true
        app.openTray(replacing: song)

        await app.receive([try folder.write(MIDIFile.bytes(bars: bars, keys: []), to: "Drums final.mid")])
        #expect(app.tray?.drafts.map(\.replaced?.id) == [song])
        await app.takeSongs()

        #expect(app.shelf?.library.songs.map(\.id) == [song])
        #expect(app.practice?.title == "Song")
        #expect(app.practice?.session.song.practiceBars.count == bars)
        #expect(!app.isLibraryOpen)
    }
}
