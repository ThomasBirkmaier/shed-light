import Foundation
import PracticeCore
import SongFolder
import Testing

@testable import ShedLight

/// Checks when the app draws the covers of the songs in the library.
@Suite("Covers of the library")
struct CoverRackTests {
    /// The files of the test.
    private let folder: WorkFolder
    /// The library of the test.
    private let shelf: SongShelf
    /// The covers.
    private let rack: CoverRack = .init()

    /// Prepares an empty library.
    init() throws {
        folder = try WorkFolder()
        shelf = try SongShelf(store: FileStore(folder: folder.url.appending(path: "Store")))
    }

    /// Returns the rings on which a drum plays, once the covers are ready.
    private func rings(of song: LibrarySong.ID) async throws -> Set<SongCover.Ring> {
        await rack.update(from: shelf)
        let cover: SongCover = try #require(rack.covers[song])
        return Set(
            SongCover.Ring.allCases.filter { ring in
                cover.rings[ring.rawValue].contains { strength in strength > 0 }
            }
        )
    }

    @Test("[SR-a18511/AK-t09y] follows a new version of the song")
    func followsNotes() async throws {
        let id: LibrarySong.ID = try await folder.importSong(keys: [38], into: shelf)
        #expect(try await rings(of: id) == [.kick, .snare])

        #expect(try await folder.importSong(keys: [42], into: shelf) == id)

        #expect(try await rings(of: id) == [.kick, .hiHat])
    }

    @Test("[SR-a18511/AK-t09y] follows the drum map of all songs and that of the song")
    func followsDrumMaps() async throws {
        let id: LibrarySong.ID = try await folder.importSong(keys: [60], into: shelf)
        #expect(try await rings(of: id) == [.kick])

        try shelf.change { library in library.drumMap = library.drumMap.assigning(.china, toKey: 60) }
        #expect(try await rings(of: id) == [.kick, .cymbals])

        try shelf.setDrumMap(DrumMap.generalMIDI.assigning(.snare, toKey: 60), of: id)
        #expect(try await rings(of: id) == [.kick, .snare])
    }

    @Test("reads the notes of a song only once, because a large library has many")
    func readsOnce() async throws {
        let id: LibrarySong.ID = try await folder.importSong(keys: [38], into: shelf)
        #expect(try await rings(of: id) == [.kick, .snare])
        // The app does not learn of a change in its own files, so it shows whether it reads them again.
        try Data(MIDIFile.bytes(bars: 8, keys: [42])).write(to: try shelf.files(of: id).midi)

        #expect(try await rings(of: id) == [.kick, .snare])
    }
}
