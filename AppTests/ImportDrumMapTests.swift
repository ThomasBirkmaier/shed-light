import Foundation
import PracticeCore
import Testing

@testable import ShedLight

/// Checks what an import does with drum maps and with keys that no drum map knows.
@Suite("Import of drum maps")
struct ImportDrumMapTests {
    /// The files of the test.
    private let folder: WorkFolder
    /// The library that the songs are for.
    private let shelf: SongShelf
    /// The tray that the files come into.
    private let tray: ImportTray

    /// Prepares an empty library and an empty tray.
    init() throws {
        folder = try WorkFolder()
        shelf = try SongShelf(store: FileStore(folder: folder.url.appending(path: "Store")))
        tray = folder.tray(for: shelf)
    }

    @Test("[SR-b3e2f5/AK-w76c] names an unknown key with its strokes")
    func namesUnknownKey() async throws {
        await tray.add([try folder.write(MIDIFile.bytes(bars: 2, keys: [90, 90]), to: "Song.mid")])

        #expect(tray.unknownKeys == [90: 2])
    }

    @Test("[SR-b3e2f5/AK-fvbb] gives the strokes on an unknown key the chosen drum and keeps the choice")
    func assignsUnknownKey() async throws {
        await tray.add([try folder.write(MIDIFile.bytes(bars: 2, keys: [90, 90]), to: "Song.mid")])
        await tray.assign(.china, toKey: 90)
        let draft: ImportDraft = try #require(tray.ready.first)
        _ = try shelf.add(draft, drumMap: tray.drumMap)

        let notes: [DrumNote] = try #require(draft.reading).song.score.notes
        #expect(notes.count { note in note.instrument == .china } == 2)
        #expect(shelf.library.drumMap == tray.drumMap)
    }

    @Test("[SR-b3e2f5/AK-hs7f] [SR-b3e2f5/AK-cmcs] reads a song with the drum map that comes with it")
    func usesDrumMap() async throws {
        let map: URL = try folder.write(Array("MAP_KeyMap_060 = 69".utf8), to: "Kit.AD2Map")
        let song: URL = try folder.write(MIDIFile.bytes(bars: 2, keys: [60]), to: "Song.mid")

        await tray.add([song, map])

        #expect(tray.drafts.first?.reading?.song.score.notes.first?.instrument == .china)
        #expect(tray.drumMapName == "Kit")
        #expect(shelf.library.drumMap.instruments == [60: .china])

        await tray.remove(try #require(tray.drafts.first))
        #expect(tray.drafts.isEmpty)
        #expect(shelf.library.drumMap.instruments == [60: .china])
    }

    @Test("[SR-b3e2f5/AK-fy7y] uses a drum map that comes alone for all songs without one of their own")
    func keepsDrumMap() async throws {
        let key: UInt8 = 60
        await tray.add([
            try folder.write(MIDIFile.bytes(bars: 2, keys: [key]), to: "One.mid"),
            try folder.write(MIDIFile.bytes(bars: 2, keys: [key]), to: "Two.mid")
        ])
        let songs: [LibrarySong.ID] = try tray.ready.compactMap { draft in
            try shelf.add(draft, drumMap: tray.drumMap)
        }
        try shelf.setDrumMap(.generalMIDI.assigning(.splash, toKey: key), of: try #require(songs.last))
        let next: ImportTray = folder.tray(for: shelf)

        await next.add([try folder.write(Array("MAP_KeyMap_060 = 69".utf8), to: "Kit.AD2Map")])

        #expect(shelf.library.drumMap.instruments == [key: .china])
        #expect(next.drafts.isEmpty)
        var drums: [DrumInstrument?] = []
        for song: LibrarySong.ID in songs {
            drums.append(try await shelf.open(song).song.score.notes.first?.instrument)
        }
        #expect(drums == [.china, .splash])
    }
}
