import Foundation
import PracticeCore
import SongFolder
import Testing

@testable import ShedLight

/// Checks that the import keeps the files and the choices of the drummer.
@Suite("Files and choices of the drummer")
struct ImportSafetyTests {
    /// The number of bars of a new MIDI file.
    private static let newBars: Int = 4

    @Test("[SR-34a996/AK-fj4w] [SR-d10d40/AK-by1b] empties the inbox and leaves files at other places alone")
    func clearsInbox() async throws {
        let folder: WorkFolder = try .init()
        let bytes: [UInt8] = MIDIFile.bytes(bars: 1, keys: [])
        let (own, sent): (URL, URL) = (
            try folder.write(bytes, to: "Mine/Song.mid"), try folder.write(bytes, to: "Inbox/Song.mid")
        )
        let collector: FileCollector = .init(
            folder: folder.url.appending(path: "Copies", directoryHint: .isDirectory),
            inbox: folder.url.appending(path: "Inbox", directoryHint: .isDirectory)
        )

        let harvest: FileCollector.Harvest = await collector.collect([own, sent])

        #expect(harvest.files.count == 2)
        #expect(try Data(contentsOf: own) == Data(bytes))
        #expect(!FileManager.default.fileExists(atPath: sent.path(percentEncoded: false)))
    }

    @Test("[SR-887067/AK-qfrw] keeps the choice of a song of its own when another file comes")
    func keepsOwnSong() async throws {
        let desk: ImportDesk = try await .init()
        await desk.tray.add([try desk.score("Alpha")])
        let first: ImportDraft = try #require(desk.tray.drafts.first)
        #expect(first.replaced?.title == "Alpha")
        await desk.tray.setReplacesEarlier(false, for: first)

        await desk.tray.add([try desk.record("Alpha", clicks: 3)])

        #expect(desk.tray.drafts.count == 1)
        #expect(desk.tray.drafts.first?.files.audio != nil)
        #expect(desk.tray.drafts.first?.replaced == nil)
    }

    /// Hands over a folder with a new MIDI file, whose song is shorter than those in the library.
    private func add(_ name: String, fromFolder album: String, to desk: ImportDesk) async throws {
        try desk.folder.write(MIDIFile.bytes(bars: Self.newBars, keys: []), to: "\(album)/\(name).mid")
        await desk.tray.add([desk.folder.url.appending(path: album, directoryHint: .isDirectory)])
    }

    @Test("[SR-887067/AK-gc0k] [SR-2b507a/AK-hjfk] makes a new song of files from a folder with another name")
    func keepsAlbumsApart() async throws {
        let desk: ImportDesk = try await .init()
        let alpha: LibrarySong.ID = try #require(desk.shelf.library.songs.first?.id)
        try desk.shelf.change { library in library.move(alpha, toAlbumNamed: "First") }

        try await add("Alpha", fromFolder: "Second", to: desk)

        let draft: ImportDraft = try #require(desk.tray.ready.first)
        #expect(draft.earlier?.id == nil)
        _ = try desk.shelf.add(draft, drumMap: desk.tray.drumMap)
        #expect(desk.shelf.library.songs(inAlbumNamed: "First").map(\.id) == [alpha])
        #expect(desk.shelf.library.songs(inAlbumNamed: "Second").map(\.title) == ["Alpha"])
        #expect(desk.shelf.library.songs.count == 3)
    }

    @Test("[SR-2b507a/AK-yyhb] offers to replace the song of the album that has the name of the folder")
    func findsSongOfAlbum() async throws {
        let desk: ImportDesk = try await .init()
        let alpha: LibrarySong.ID = try #require(desk.shelf.library.songs.first?.id)
        try desk.shelf.change { library in
            library.move(alpha, toAlbumNamed: "First")
            library.rename(song: alpha, to: "Ember")
        }

        try await add("Alpha", fromFolder: "First", to: desk)

        let draft: ImportDraft = try #require(desk.tray.ready.first)
        #expect(draft.replaced?.id == alpha)
        _ = try desk.shelf.add(draft, drumMap: desk.tray.drumMap)
        #expect(desk.shelf.library.songs(inAlbumNamed: "First").map(\.title) == ["Ember"])
        #expect(try await desk.shelf.open(alpha).song.score.notes.count == Self.newBars * 4)
    }

    @Test("[SR-887067/AK-rrtb] offers to replace the first of two songs of an album with the same file name")
    func findsFirstNamesake() async throws {
        let desk: ImportDesk = try await .init()
        let alpha: LibrarySong.ID = try #require(desk.shelf.library.songs.first?.id)
        try desk.shelf.change { library in library.move(alpha, toAlbumNamed: "First") }
        try await add("Alpha", fromFolder: "Second", to: desk)
        let second: ImportDraft = try #require(desk.tray.ready.first)
        let namesake: LibrarySong.ID = try #require(
            try desk.shelf.add(second, drumMap: desk.tray.drumMap)
        )
        desk.tray.drop(second)
        try desk.shelf.change { library in library.move(namesake, toAlbumNamed: "First") }
        let before: LibrarySong? = desk.shelf.library.song(namesake)

        try await add("Alpha", fromFolder: "First", to: desk)

        let draft: ImportDraft = try #require(desk.tray.ready.first)
        #expect(draft.replaced?.id == alpha)
        #expect(try desk.shelf.add(draft, drumMap: desk.tray.drumMap) == alpha)
        #expect(desk.shelf.library.songs(inAlbumNamed: "First").map(\.id) == [alpha, namesake])
        #expect(desk.shelf.library.song(namesake) == before)
    }

    @Test("[SR-34a996/AK-yypx] takes only the files that lie directly in a folder")
    func leavesInnerFolder() async throws {
        let desk: ImportDesk = try await .init()
        _ = try desk.score("Album/Inner/Delta")

        try await add("Gamma", fromFolder: "Album", to: desk)

        #expect(desk.tray.drafts.map(\.title) == ["Gamma"])
        #expect(desk.tray.leftovers.isEmpty)
    }

    @Test("[SR-ed4576/AK-t7z3] puts the songs of a folder into the album in the order of their numbers")
    func ordersNumberedSongs() async throws {
        let desk: ImportDesk = try await .init()
        let names: [String] = (1...10).map { number in "\(number) Song" }
        for name: String in names.reversed() {
            _ = try desk.score("Album/\(name)")
            _ = try desk.record("Album/\(name)", clicks: 1)
        }

        await desk.tray.add([desk.folder.url.appending(path: "Album", directoryHint: .isDirectory)])
        for draft: ImportDraft in desk.tray.ready {
            _ = try desk.shelf.add(draft, drumMap: desk.tray.drumMap)
        }

        #expect(desk.shelf.library.songs(inAlbumNamed: "Album").map(\.title) == names)
    }

    @Test("[SR-ed4576/AK-c50j] brings no song back that has left the tray when another file comes")
    func forgetsTakenSong() async throws {
        let desk: ImportDesk = try await .init()
        await desk.tray.add([try desk.score("Gamma"), try desk.score("Delta"), try desk.score("Zeta")])
        #expect(desk.tray.drafts.count == 3)
        // The library has the first song now, and the drummer does not want the next one.
        desk.tray.drop(try #require(desk.tray.drafts.first))
        await desk.tray.remove(try #require(desk.tray.drafts.first))
        let left: [String] = desk.tray.drafts.map(\.title)

        await desk.tray.add([try desk.score("Epsilon")])

        #expect(left.count == 1)
        #expect(Set(desk.tray.drafts.map(\.title)) == Set(left + ["Epsilon"]))
    }

    @Test("[SR-b3e2f5/AK-htyd] takes a new drum map for the keys that the drummer has given a drum before")
    func takesNewDrumMap() async throws {
        let key: UInt8 = 60
        let desk: ImportDesk = try await .init()
        await desk.tray.add([try desk.folder.write(MIDIFile.bytes(bars: 1, keys: [key]), to: "Gamma.mid")])
        await desk.tray.assign(.china, toKey: key)
        #expect(desk.tray.drumMap.instruments[key] == .china)

        await desk.tray.add([try desk.folder.write(Array("MAP_KeyMap_060 = 38".utf8), to: "Kit.AD2Map")])

        #expect(desk.tray.drumMap.instruments[key] != nil)
        #expect(desk.tray.drumMap.instruments[key] != .china)
    }
}
