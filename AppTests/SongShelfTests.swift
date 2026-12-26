import Foundation
import PracticeCore
import Testing

@testable import ShedLoop

/// Checks how the app keeps the songs of the drummer.
@Suite("Song shelf")
struct SongShelfTests {
    /// The files of the test.
    private let folder: WorkFolder
    /// Keeps the songs.
    private let store: FileStore

    /// Prepares an empty library.
    init() throws {
        folder = try WorkFolder()
        store = FileStore(folder: folder.url.appending(path: "Store"))
    }

    @Test("[SR-be3d20/AK-kqnt] opens a song with what the drummer changed in it after a new start")
    func keepsSong() async throws {
        let first: SongShelf = try .init(store: store)
        let id: LibrarySong.ID = try await folder.importSong(keys: [], into: first)
        let opened: SongShelf.OpenedSong = try await first.open(id)
        var session: PracticeSession = .init(song: opened.song, record: opened.record, settings: .standard)
        let start: PracticeCore.Position = opened.song.practiceBars[2].range.lowerBound
        _ = session.handle(.addSectionStart(start, name: "Riff"))
        try first.save(session, of: id)

        let second: SongShelf = try .init(store: store)
        let again: SongShelf.OpenedSong = try await second.open(id)

        #expect(second.library.song(id)?.title == "Song")
        #expect(again.record == session.record)
        #expect(again.song.sections.contains { section in section.range.lowerBound == start })
    }

    /// Puts files into a new tray and returns the first song.
    private func draft(_ files: [URL], for shelf: SongShelf) async throws -> (ImportDraft, ImportTray) {
        let tray: ImportTray = folder.tray(for: shelf)
        await tray.add(files)
        return (try #require(tray.ready.first), tray)
    }

    @Test(
        "[SR-887067/AK-dm5b] keeps the changes of the drummer and the recording after a new export of the drums"
    )
    func keepsChanges() async throws {
        let shelf: SongShelf = try .init(store: store)
        let song: URL = try folder.writeSong("Song", lateBy: 0.11)
        let (first, tray): (ImportDraft, ImportTray) = try await draft(
            [song.appendingPathExtension("mid"), song.appendingPathExtension("wav")],
            for: shelf
        )
        let id: LibrarySong.ID = try #require(try shelf.add(first, drumMap: tray.drumMap))
        let opened: SongShelf.OpenedSong = try await shelf.open(id)
        var session: PracticeSession = .init(song: opened.song, record: opened.record, settings: .standard)
        _ = session.handle(.addSectionStart(opened.song.practiceBars[2].range.lowerBound, name: "Riff"))
        try shelf.save(session, of: id)

        let (second, nextTray): (ImportDraft, ImportTray) = try await draft(
            [song.appendingPathExtension("mid")],
            for: shelf
        )
        #expect(second.earlier?.title == "Song")
        #expect(try shelf.add(second, drumMap: nextTray.drumMap) == id)

        let again: SongShelf.OpenedSong = try await shelf.open(id)
        #expect(shelf.library.songs.count == 1)
        #expect(again.record == session.record)
        #expect(!again.recordings.band.left.isEmpty)
    }

    @Test("[SR-887067/AK-qfrw] makes a second song of files with the same name if the drummer wants so")
    func addsSecondSong() async throws {
        let shelf: SongShelf = try .init(store: store)
        let id: LibrarySong.ID = try await folder.importSong(keys: [], into: shelf)
        let (second, tray): (ImportDraft, ImportTray) = try await draft(
            [folder.url.appending(path: "Song.mid")],
            for: shelf
        )

        await tray.setReplacesEarlier(false, for: second)
        let other: LibrarySong.ID? = try shelf.add(second, drumMap: tray.drumMap)

        #expect(other != id)
        #expect(shelf.library.songs.map(\.title) == ["Song", "Song 2"])
    }

    @Test("[SR-887067/AK-fncj] finds the song again after it moved into an album")
    func findsMovedSong() async throws {
        let shelf: SongShelf = try .init(store: store)
        let id: LibrarySong.ID = try await folder.importSong(keys: [], into: shelf)
        try shelf.change { library in library.move(id, to: library.album(named: "Album"), at: 0) }

        let again: LibrarySong.ID = try await folder.importSong(keys: [], into: shelf)

        #expect(again == id)
        #expect(shelf.library.albums.map(\.songs) == [[id]])
    }

    @Test("[SR-34a996/AK-b981] opens a song after the original is gone")
    func keepsCopy() async throws {
        let shelf: SongShelf = try .init(store: store)
        let id: LibrarySong.ID = try await folder.importSong(keys: [], into: shelf)
        try FileManager.default.removeItem(at: folder.url.appending(path: "Song.mid"))

        #expect(try await shelf.open(id).song.practiceBars.count == 8)
    }

    @Test("[SR-be3d20/AK-wvhn] deletes the files of a song")
    func deletesSong() async throws {
        let shelf: SongShelf = try .init(store: store)
        let id: LibrarySong.ID = try await folder.importSong(keys: [], into: shelf)
        let file: String = try store.files(of: id).midi.path(percentEncoded: false)
        #expect(FileManager.default.fileExists(atPath: file))

        try shelf.remove(id)

        #expect(!FileManager.default.fileExists(atPath: file))
        #expect(try SongShelf(store: store).library.songs.isEmpty)
    }

    @Test("[SR-be3d20/AK-y7ps] does not replace a list that it cannot read")
    func keepsDamagedList() throws {
        let list: URL = try folder.write([1, 2, 3], to: "Store/library.json")

        #expect(throws: (any Error).self) { try SongShelf(store: store) }
        #expect(try Data(contentsOf: list) == Data([1, 2, 3]))
    }
}
