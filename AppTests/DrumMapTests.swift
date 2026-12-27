import Foundation
import PracticeCore
import SongFolder
import Testing

@testable import ShedLight

/// Checks how the drummer changes the drums of the keys.
@Suite("Drum maps")
struct DrumMapTests {
    /// The files of the test.
    private let folder: WorkFolder
    /// The library of the test.
    private let shelf: SongShelf

    /// Prepares an empty library.
    init() throws {
        folder = try WorkFolder()
        shelf = try SongShelf(store: FileStore(folder: folder.url.appending(path: "Store")))
    }

    /// Lets key 60 play a drum in all songs without a map of their own.
    private func assign(_ drum: DrumInstrument) throws {
        let key: UInt8 = 60
        try shelf.change { library in library.drumMap = library.drumMap.assigning(drum, toKey: key) }
    }

    /// Returns the drum of the first stroke of a song.
    private func firstDrum(of id: LibrarySong.ID) async throws -> DrumInstrument? {
        try await shelf.open(id).song.score.notes.first?.instrument
    }

    @Test("[SR-bcced5/AK-r02b] gives a song in the library the drum of the map for all songs")
    func changesAllSongs() async throws {
        let id: LibrarySong.ID = try await folder.importSong(keys: [60], into: shelf)
        #expect(try await firstDrum(of: id) == .other)

        try assign(.china)

        #expect(try await firstDrum(of: id) == .china)
    }

    @Test("[SR-bcced5/AK-bycw] keeps the drums of a song with a map of its own")
    func keepsOwnMap() async throws {
        let id: LibrarySong.ID = try await folder.importSong(keys: [60], into: shelf)
        try shelf.setDrumMap(DrumMap.generalMIDI.assigning(.splash, toKey: 60), of: id)

        try assign(.china)

        #expect(try await firstDrum(of: id) == .splash)
    }

    @Test("[SR-bcced5/AK-g915] uses the map for all songs again")
    func returnsToCommonMap() async throws {
        let id: LibrarySong.ID = try await folder.importSong(keys: [60], into: shelf)
        try shelf.setDrumMap(DrumMap.generalMIDI.assigning(.splash, toKey: 60), of: id)
        try assign(.china)

        try shelf.setDrumMap(nil, of: id)

        #expect(try await firstDrum(of: id) == .china)
    }

    @Test("[SR-bcced5/AK-jjtk] counts the strokes on each key of a song")
    func countsStrokes() async throws {
        let id: LibrarySong.ID = try await folder.importSong(keys: [60, 60], into: shelf)

        #expect(try await shelf.strokes(of: id) == [36: 30, 60: 2])
    }

    @Test("[SR-bcced5/AK-f4cm] names a file that holds no drum map")
    func refusesOtherFile() throws {
        let url: URL = try folder.write([1, 2, 3], to: "Notes.AD2Map")
        let file: ImportFile = .init(url: url, kind: .drumMap, album: nil)

        let error: DrumMapError? = #expect(throws: DrumMapError.self) { try file.drumMap() }

        #expect(error.map(ErrorWords.text) == "“Notes” holds no drum map that the app can read.")
    }
}
