import CoreGraphics
import Foundation
import PracticeCore
import SongFolder
import Testing

@testable import ShedLight

/// Checks how one song follows the other, and what each of them keeps meanwhile.
@Suite("Lists")
struct ListTests {
    /// The files of the test.
    private let folder: WorkFolder
    /// An app with two songs in a playlist, from which the first one is open.
    private let app: AppModel
    /// The songs of the playlist.
    private let songs: [LibrarySong.ID]

    /// Takes two songs into the library and opens the first one from a playlist.
    init() async throws {
        folder = try WorkFolder()
        let new: AppModel = .init(store: FileStore(folder: folder.url.appending(path: "Store")))
        await new.start()
        for name: String in ["First", "Second"] {
            await new.receive([try folder.write(MIDIFile.bytes(bars: 8, keys: []), to: "\(name).mid")])
            await new.takeSongs()
        }
        let imported: [LibrarySong.ID] = new.shelf?.library.songs.map(\.id) ?? []
        let playlist: Gig.ID = try #require(new.addPlaylist(named: "Playlist"))
        new.changeLibrary { library in library.setSongs(imported, of: playlist) }
        await new.pick(imported.first, from: .playlist(playlist))
        app = new
        songs = imported
    }

    /// Waits until the app neither opens a song nor is about to start one.
    private func settle() async throws {
        while app.isGoingOn || app.openingSong != nil {
            try await Task.sleep(for: .milliseconds(10))
        }
    }

    @Test(
        "[SR-95bed6/AK-t3wq] plays the next song of the playlist from its start, and stops after the last one"
    )
    func playsPlaylist() async {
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

    @Test("[SR-95bed6/AK-t3wq] starts the next song from its start as soon as one is over")
    func goesOnByItself() async throws {
        await app.pick(songs.last, from: app.settings.openList)
        app.practice?.send(.loopBars(2..<4))
        await app.pick(songs.first, from: app.settings.openList)

        app.practice?.songEnded()
        #expect(app.isGoingOn)
        try await settle()

        #expect(app.settings.openSong == songs.last)
        #expect(app.practice?.session.isPlaying == true)
        #expect(app.practice?.session.stage == .song)
        #expect(app.practice?.session.round.start == .zero)
        app.practice?.stop()
    }

    @Test("[SR-95bed6/AK-xwvx] lets no song follow one that the drummer opened outside of the playlist")
    func stopsOutsideList() async throws {
        app.setRepetition(.list)
        await app.pick(songs.first, from: nil)

        app.practice?.songEnded()
        try await settle()

        #expect(app.settings.openSong == songs.first)
        #expect(app.practice?.session.isPlaying == false)
    }

    @Test("[SR-95bed6/AK-v2kd] stays with a song whose notes the drummer compares with the recording")
    func staysWhileComparing() async throws {
        app.checkNotes()
        app.isMatching = true

        app.practice?.songEnded()
        #expect(!app.isGoingOn)
        #expect(app.settings.openSong == songs.first)

        app.closeLibrary()
        app.practice?.songEnded()
        try await settle()
        #expect(app.settings.openSong == songs.last)
        app.practice?.stop()
    }

    @Test("[SR-95bed6/AK-v2kd] opens the song whose page the drummer sees, and not the next one of the list")
    func opensSongOfPage() async throws {
        let list: OpenList? = app.settings.openList
        app.practice?.songEnded()
        #expect(app.isGoingOn)
        while app.openingSong == nil {
            await Task.yield()
        }
        app.checkNotes()
        await app.openBehindLibrary(try #require(songs.first))
        try await settle()

        #expect(app.settings.openSong == songs.first)
        #expect(app.settings.openList == list)
        #expect(app.practice?.session.isPlaying == false)
    }

    @Test("shows until the end that a song gets ready that the drummer has tapped twice")
    func showsSecondOpening() async throws {
        let song: LibrarySong.ID = try #require(songs.last)
        let first: Task<Void, Never> = .init { await app.pick(song, from: nil) }
        let second: Task<Void, Never> = .init { await app.pick(song, from: nil) }
        await first.value
        #expect(app.openingSong == song || app.settings.openSong == song)

        await second.value
        #expect(app.openingSong == nil)
        #expect(app.settings.openSong == song)
    }

    @Test("[SR-95bed6/AK-c2sz] plays the next song of the list also after the song of a page did not open")
    func keepsListAfterFailure() async throws {
        let list: OpenList? = app.settings.openList
        let other: LibrarySong.ID = try #require(songs.last)
        let score: URL = try #require(try app.shelf?.files(of: other).midi)
        let content: Data = try .init(contentsOf: score)
        try Data([1]).write(to: score)

        await app.openBehindLibrary(other)
        #expect(app.problem != nil)
        #expect(app.settings.openSong == songs.first)
        #expect(app.settings.openList == list)

        try content.write(to: score)
        app.practice?.songEnded()
        try await settle()
        #expect(app.settings.openSong == other)
        #expect(app.practice?.session.isPlaying == true)

        await app.openBehindLibrary(try #require(songs.first))
        #expect(app.settings.openSong == songs.first)
        #expect(app.settings.openList == nil)
    }

    @Test("[SR-95bed6/AK-v2kd] does not cover a page that the drummer opens while a song gets ready")
    func keepsNewPage() async throws {
        let song: LibrarySong.ID = try #require(songs.last)
        app.isLibraryOpen = true
        let list: OpenList? = app.settings.openList
        let picking: Task<Void, Never> = .init { await app.pick(song, from: list) }
        while app.openingSong == nil {
            await Task.yield()
        }
        app.libraryPages = [.song(song)]
        await app.openBehindLibrary(song)
        await picking.value

        #expect(app.settings.openSong == song)
        #expect(app.isLibraryOpen)
        #expect(app.libraryPages == [.song(song)])
    }

    @Test("[SR-95bed6/AK-jt7q] opens the song that the drummer picks shortly before another one is over")
    func keepsChoice() async throws {
        let ended: PracticeModel = try #require(app.practice)
        let choice: Task<Void, Never> = .init { await app.pick(nil, from: nil) }
        let end: Task<Void, Never> = .init { ended.songEnded() }
        await end.value
        await choice.value
        try await settle()

        #expect(app.settings.openSong == nil)
        #expect(app.practice?.title == DemoSong.title)
        #expect(app.practice?.session.isPlaying == false)
    }

    @Test("[SR-95bed6/AK-jt7q] stays with a song that the drummer starts again after its end")
    func staysWithSong() async throws {
        let ended: PracticeModel = try #require(app.practice)

        ended.songEnded()
        ended.send(.togglePlayback)
        try await settle()

        #expect(app.practice === ended)
        #expect(ended.session.isPlaying)
        ended.stop()
    }

    @Test("[SR-95bed6/AK-jt7q] stays with a song in which a finger still marks bars at its end")
    func staysWhileMarking() async throws {
        let ended: PracticeModel = try #require(app.practice)
        ended.handle(.preview(.loopBars(2..<4), finger: .zero))

        ended.songEnded()
        try await settle()

        #expect(app.practice === ended)
        #expect(ended.shown.loopBars == 2..<4)
        #expect(!ended.session.isPlaying)
    }

    @Test("[SR-95bed6/AK-jt7q] starts no song after something else took the sound")
    func staysSilent() async throws {
        app.practice?.songEnded()
        while app.openingSong == nil {
            await Task.yield()
        }
        app.stay()
        try await settle()

        #expect(!app.isGoingOn)
        #expect(app.practice?.session.isPlaying == false)
    }

    @Test("[SR-085b4c/AK-y68s] comes back to the bars and the place that the drummer left in a song")
    func keepsPlace() async throws {
        let place: Position = .init(sixteenths: 50)
        app.practice?.send(.loopBars(2..<4))
        app.practice?.send(.togglePlayback)
        app.practice?.send(.reach(place))
        app.practice?.stop()
        let left: PracticeSession = try #require(app.practice?.session)

        await app.pick(songs.last, from: nil)
        #expect(app.practice?.session.loopBars != left.loopBars)
        await app.pick(songs.first, from: nil)

        #expect(left.position == place)
        #expect(app.practice?.session.stage == .marking)
        #expect(app.practice?.session.loopBars == left.loopBars)
        #expect(app.practice?.session.position == place)
    }

    @Test("[SR-79280c/AK-ty5t] keeps the place of notes that still move when the display goes dark")
    func keepsPlaceInTheDark() async {
        let place: Position = .init(sixteenths: 50)
        app.practice?.handle(.scrub(place))

        await app.followUnseen()

        #expect(app.practice?.preview == nil)
        #expect(app.practice?.session.position == place)
    }

    @Test("[SR-085b4c/AK-w9rn] comes back to the same bars after the song got new files")
    func keepsPlaceInNewFiles() async throws {
        let bars: Int = 12
        app.practice?.send(.loopBars(2..<4))
        await app.pick(songs.last, from: nil)

        app.openTray(replacing: songs.first)
        await app.receive([try folder.write(MIDIFile.bytes(bars: bars, keys: []), to: "New.mid")])
        await app.takeSongs()

        #expect(app.settings.openSong == songs.first)
        #expect(app.practice?.session.song.practiceBars.count == bars)
        #expect(app.practice?.session.loopBars == 2..<4)
    }

    @Test("[SR-5482cf/AK-g3wt] brings back the levels of a song when the drummer opens it again")
    func keepsLevels() async {
        app.settings.sound.band.isMuted = true
        app.settings.sound.click = SoundLevel(value: 0.4)

        await app.pick(songs.last, from: nil)
        #expect(!app.settings.sound.band.isMuted)
        app.settings.sound.click = SoundLevel(value: 1)
        await app.pick(songs.first, from: nil)

        #expect(app.settings.sound.band.isMuted)
        #expect(app.settings.sound.click == SoundLevel(value: 0.4))
    }

    @Test("[SR-95bed6/AK-bbfj] follows a choice of what repeats that comes while a song opens")
    func keepsRepetition() async {
        let choice: Task<Void, Never> = .init { await app.pick(songs.last, from: app.settings.openList) }
        while app.openingSong == nil {
            await Task.yield()
        }

        app.setRepetition(.song)
        await choice.value

        #expect(app.settings.openSong == songs.last)
        #expect(app.practice?.session.settings.repetition == .song)
        #expect(app.settings.practice.repetition == .song)
    }

    @Test("[SR-cae53c/AK-t7qe] shows the new title of the open song")
    func followsTitle() {
        #expect(app.title == "First")

        app.changeLibrary { library in
            app.settings.openSong.map { song in library.rename(song: song, to: "Ember") }
        }

        #expect(app.title == "Ember")
    }
}
