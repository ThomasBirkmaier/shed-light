import Foundation
import PracticeCore
import SongFolder
import Testing

@testable import ShedLight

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

    @Test("[SR-3f77c2/AK-gr5c] shows the library if no song can be open")
    func showsLibraryWithoutSong() async {
        // Without its sound, the app can open no song.
        let app: AppModel = .init(store: store)

        await app.openDemo()

        #expect(app.practice == nil)
        #expect(app.problem != nil)
        #expect(app.isLibraryOpen)
    }

    @Test("[SR-3f77c2/AK-gr5c] keeps the reason for its silence when it shows the library")
    func keepsReasonWithoutSound() async {
        let app: AppModel = .init(store: store)
        app.problem = Problem(title: "The app cannot play sound", message: "Too little memory")

        await app.openFirstSong()

        #expect(app.problem?.title == "The app cannot play sound")
        #expect(app.isLibraryOpen)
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

    @Test("[SR-3f77c2/AK-dy39] opens the song that the drummer asks for last")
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

    @Test("[SR-085b4c/AK-p3sk] opens a song with its new drum map while it plays")
    func changesDrumMapOfPlayingSong() async throws {
        let app: AppModel = try await importSong("Song")
        let song: LibrarySong.ID = try #require(app.settings.openSong)
        let old: PracticeModel = try #require(app.practice)
        old.send(.loopBars(1..<3))
        old.send(.togglePlayback)
        let map: DrumMap = .generalMIDI.assigning(.ride, toKey: 100)

        await app.setDrumMap(map, of: song)
        old.send(.togglePlayback)
        old.stop()

        #expect(app.practice !== old)
        #expect(app.practice?.session.record.drumMap == map)
        #expect(app.practice?.session.loopBars == 1..<3)
        #expect(app.drumMap(of: song) == map)
    }

    @Test("[SR-34a996/AK-d5zn] does not close the list when new files have come in")
    func keepsListOpen() async throws {
        let app: AppModel = try await importSong("Song")

        await app.receive([try folder.write(MIDIFile.bytes(bars: 8, keys: []), to: "Next.mid")])
        await app.openDemo()

        #expect(app.isLibraryOpen)
        #expect(app.tray?.ready.map(\.title) == ["Next"])
    }

    @Test("[SR-34a996/AK-d5zn] shows new songs from another app whatever page of the library was open")
    func showsNewSongs() async throws {
        let app: AppModel = try await importSong("Song")
        app.checkNotes()

        await app.receive([try folder.write(MIDIFile.bytes(bars: 8, keys: []), to: "Next.mid")])

        #expect(app.isLibraryOpen)
        #expect(app.libraryPages.map(\.isNewFiles) == [true])
        #expect(app.tray?.ready.map(\.title) == ["Next"])

        app.libraryPages.removeLast()
        #expect(app.tray == nil)
        #expect(app.isLibraryOpen)
    }

    @Test("[SR-fec05e/AK-jkfh] takes files from another app for the song that waits for a new version")
    func takesFilesForSong() async throws {
        let bars: Int = 12
        let app: AppModel = try await importSong("Song")
        let song: LibrarySong.ID = try #require(app.shelf?.library.songs.first?.id)
        app.practice?.send(.loopBars(1..<3))
        app.isLibraryOpen = true
        app.openTray(replacing: song)

        await app.receive([try folder.write(MIDIFile.bytes(bars: bars, keys: []), to: "Drums final.mid")])
        #expect(app.tray?.drafts.map(\.replaced?.id) == [song])
        await app.takeSongs()

        #expect(app.shelf?.library.songs.map(\.id) == [song])
        #expect(app.practice?.title == "Song")
        #expect(app.practice?.session.song.practiceBars.count == bars)
        #expect(app.practice?.session.stage == .marking)
        #expect(app.practice?.session.loopBars == 1..<3)
        #expect(!app.isLibraryOpen)
    }

    @Test("[SR-085b4c/AK-p3sk] opens the new files of a song when another song cannot come in with them")
    func opensNewFilesAfterFailure() async throws {
        let bars: Int = 12
        let app: AppModel = try await importSong("Song")
        app.isLibraryOpen = true
        await app.receive([
            try folder.write(MIDIFile.bytes(bars: bars, keys: []), to: "Song.mid"),
            try folder.write(MIDIFile.bytes(bars: bars, keys: []), to: "Zone.mid")
        ])
        let ready: [ImportDraft] = try #require(app.tray?.ready)
        #expect(ready.map(\.title) == ["Song", "Zone"])
        try FileManager.default.removeItem(at: try #require(ready.last?.files.midi))

        await app.takeSongs()

        #expect(app.problem != nil)
        #expect(app.practice?.session.song.practiceBars.count == bars)
        app.practice?.send(.loopBars(1..<3))
        let song: LibrarySong.ID = try #require(app.settings.openSong)
        let kept: SongRecord? = try app.shelf?.record(of: song)
        #expect(kept == app.practice?.session.record)
    }

    @Test("[SR-6ca7dd/AK-n6p5] keeps the loop when the drummer picks the open song while it gets new files")
    func keepsLoopOfPickedSong() async throws {
        let app: AppModel = try await importSong("Song")
        app.practice?.send(.loopBars(1..<3))
        app.isLibraryOpen = true
        let opening: Task<Void, Never> = .immediate { await app.reopen() }
        #expect(app.openingSong != nil)

        await app.pick(app.settings.openSong, from: nil)
        await opening.value

        #expect(!app.isLibraryOpen)
        #expect(app.practice?.session.loopBars == 1..<3)
    }

    @Test("[SR-6ca7dd/AK-p3zw] [SR-6ca7dd/AK-n6p5] shows a new version of the open song in the same loop")
    func showsNewVersion() async throws {
        // [SR-6ca7dd/AK-gm2v]
        let bars: Int = 12
        let app: AppModel = .init(store: store)
        await app.start()
        let keeper: FolderKeeper = try #require(app.keeper)
        let reader: FolderReader = .init(root: folder.url.appending(path: "Cloud"))
        _ = try folder.writeSong("Cloud/Song", lateBy: 0)
        await keeper.take(try await reader.look())
        await keeper.finish()
        await app.open(try #require(app.shelf?.library.songs.first?.id))

        _ = try folder.writeSong("Cloud/Other", lateBy: 0)
        await keeper.take(try await reader.look())
        await keeper.finish()
        #expect(app.practice?.title == "Song")
        #expect(app.practice?.news == nil)

        app.practice?.send(.loopBars(1..<3))
        try folder.write(MIDIFile.bytes(bars: bars, keys: []), to: "Cloud/Song.mid")
        await keeper.take(try await reader.look())
        await keeper.finish()
        #expect(app.practice?.title == "Song")
        #expect(app.practice?.session.song.practiceBars.count == bars)
        #expect(app.practice?.session.stage == .marking)
        #expect(app.practice?.session.loopBars == 1..<3)
        #expect(app.practice?.news == "New version")
        app.practice?.send(.togglePlayback)
        #expect(app.practice?.news == nil)
    }

    @Test("[SR-6ca7dd/AK-j0t8] lets a song play on before new files come in")
    func waitsForPause() async throws {
        let app: AppModel = try await importSong("Song")
        app.practice?.send(.togglePlayback)
        #expect(app.practice?.session.isPlaying == true)

        let wait: Task<Bool, Never> = .immediate {
            await app.waitForPause()
            return app.practice?.session.isPlaying == true
        }
        app.practice?.stop()

        #expect(await !wait.value)
    }

    @Test("[SR-6ca7dd/AK-f1v1] changes nothing in a song that opens again with new files")
    func locksClosingSong() async throws {
        let app: AppModel = try await importSong("Song")
        let old: PracticeModel = try #require(app.practice)
        let record: SongRecord = old.session.record

        let opening: Task<Void, Never> = .immediate { await app.reopen() }
        old.send(.togglePlayback)
        let bars: [PracticeBar] = old.session.song.practiceBars
        old.send(.addSectionStart(bars[1].range.lowerBound, name: "Break"))
        old.send(.loopBars(1..<3))
        #expect(!old.session.isPlaying)
        #expect(old.session.record == record)
        #expect(old.news == "Updating the song")

        await opening.value
        app.practice?.send(.togglePlayback)
        #expect(app.practice !== old)
        #expect(app.practice?.session.isPlaying == true)
    }

    @Test("[SR-fec05e/AK-w7rd] shows the library from its start again after a new file of a song")
    func leavesPageOfSong() async throws {
        let app: AppModel = try await importSong("Song")
        let song: LibrarySong.ID = try #require(app.settings.openSong)
        for isFromNotes: Bool in [true, false] {
            if isFromNotes {
                app.checkNotes()
            } else {
                app.isLibraryOpen = true
                app.libraryPages = [.song(song)]
            }
            app.openTray(replacing: song)
            await app.receive([try folder.write(MIDIFile.bytes(bars: 9, keys: []), to: "New.mid")])
            await app.takeSongs()

            #expect(!app.isLibraryOpen)
            #expect(app.libraryPages.isEmpty)
            #expect(!app.comesFromNotes)
        }
    }
}
