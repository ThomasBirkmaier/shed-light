import Foundation
import PracticeCore
import SongFolder
import Testing

@testable import ShedLight

/// Checks that new versions of a drum map from the folder leave the drums that the drummer has set.
@Suite("Drum maps from the folder")
struct FolderDrumMapTests {
    /// The number of bars of each new song in the folder.
    private static let bars: Int = 8
    /// The key that the drummer gives another drum, one that only the file changes, and one that the file gets later.
    private static let keys: [UInt8] = [60, 61, 62]
    /// Three versions of a drum map.
    ///
    /// A new one always has another size, because the app counts whole seconds.
    private static let maps: [[UInt8]] = [
        ["060 = 69", "061 = 69"], ["060 = 36", "061 = 36", "062 = 1"], ["060 = 38", "061 = 38"]
    ]
    .map { lines in .init(lines.map { line in "MAP_KeyMap_\(line)\n" }.joined().utf8) }

    /// The folder and the library.
    private let cloud: CloudRehearsal

    /// Prepares an empty folder and an empty library.
    init() throws {
        cloud = try CloudRehearsal()
    }

    /// Lets a song come in from the folder "Album".
    private func takeSong() async throws -> LibrarySong.ID {
        try cloud.writeSong("Album/Song")
        try cloud.writeScore("Album/Song.mid", bars: Self.bars, keys: [Self.keys[0]])
        try await cloud.sync()
        return try #require(cloud.songs.first?.id)
    }

    /// Puts a version of the drum map into the folder and lets the library follow.
    private func take(version: Int, as path: String) async throws {
        try cloud.write(Self.maps[version], to: path)
        try await cloud.sync()
    }

    /// Gives a key another drum by hand, in the drum map that holds for a song.
    private func setDrum(_ drum: DrumInstrument, of song: LibrarySong.ID) throws {
        try cloud.shelf.setDrum(drum, toKey: Self.keys[0], of: song)
        if try cloud.shelf.record(of: song).drumMap == nil {
            try cloud.shelf.change { library in
                library.drumMap = library.drumMap.assigning(drum, toKey: Self.keys[0])
            }
        }
    }

    /// Gives a song a drum map of its own, in which two keys have a drum that differs from General MIDI.
    private func giveOwnMap(to song: LibrarySong.ID) throws -> DrumMap {
        let own: DrumMap = .generalMIDI.assigning(.crashLeft, toKey: Self.keys[0])
            .assigning(.china, toKey: Self.keys[1])
        try cloud.shelf.setDrumMap(own, of: song)
        return own
    }

    /// Returns what the library took from the folder.
    private func storedMemory() throws -> FolderMemory { try #require(try cloud.store.folderMemory()) }

    /// Returns the drums of the three keys in a song.
    private func drums(of song: LibrarySong.ID) throws -> [DrumInstrument?] {
        let map: DrumMap = try cloud.shelf.record(of: song).drumMap ?? cloud.shelf.library.drumMap
        return Self.keys.map { key in map.instruments[key] }
    }

    @Test(
        "[SR-99dc5e/AK-pbr3] keeps the drum that the drummer gave a key in all new versions of the drum map",
        arguments: ["Album/Kit.AD2Map", "Kit.AD2Map"]
    )
    func keepsDrumOfDrummer(path: String) async throws {
        try cloud.write(Self.maps[0], to: path)
        let song: LibrarySong.ID = try await takeSong()
        #expect(try drums(of: song) == [.china, .china, nil])
        try setDrum(.crashLeft, of: song)

        try await take(version: 1, as: path)

        #expect(try drums(of: song) == [.crashLeft, .crashRight, .kick])
        #expect(try await cloud.firstDrums() == ["Song": .crashLeft])

        try await take(version: 2, as: path)

        #expect(try drums(of: song) == [.crashLeft, .splash, nil])
    }

    @Test("[SR-99dc5e/AK-djpg] leaves a song the drum map that it had before its folder got one")
    func keepsOwnDrumMap() async throws {
        let song: LibrarySong.ID = try await takeSong()
        let own: DrumMap = try giveOwnMap(to: song)

        for version: Int in Self.maps.indices {
            try await take(version: version, as: "Album/Kit.AD2Map")

            #expect(try cloud.shelf.record(of: song).drumMap == own)
            #expect(cloud.stage.changes.last?.contains(song) == false)
        }
    }

    @Test("[SR-99dc5e/AK-xtxr] leaves a song its own drum map after another one of the folder has gone")
    func keepsOwnDrumMapAfterRemoval() async throws {
        try cloud.write(Self.maps[0], to: "Album/Kit.AD2Map")
        try await cloud.sync()
        try cloud.remove("Album/Kit.AD2Map")
        let song: LibrarySong.ID = try await takeSong()
        let own: DrumMap = try giveOwnMap(to: song)

        try await take(version: 1, as: "Album/New.AD2Map")

        #expect(try cloud.shelf.record(of: song).drumMap == own)
    }

    @Test("[SR-99dc5e/AK-xtxr] leaves a song the drum map that replaced the one of its folder")
    func keepsReplacedDrumMap() async throws {
        try cloud.write(Self.maps[0], to: "Album/Kit.AD2Map")
        let song: LibrarySong.ID = try await takeSong()
        let own: DrumMap = try giveOwnMap(to: song)

        try await take(version: 1, as: "Album/Kit.AD2Map")

        #expect(try cloud.shelf.record(of: song).drumMap == own)
    }

    @Test("[SR-99dc5e/AK-pbr3] changes only one key of the version that the song has now")
    func changesKeyOfNewVersion() async throws {
        try cloud.write(Self.maps[0], to: "Album/Kit.AD2Map")
        let song: LibrarySong.ID = try await takeSong()
        try await take(version: 1, as: "Album/Kit.AD2Map")

        try cloud.shelf.setDrum(.crashLeft, toKey: Self.keys[0], of: song)
        #expect(try drums(of: song) == [.crashLeft, .crashRight, .kick])
        try await take(version: 2, as: "Album/Kit.AD2Map")

        #expect(try drums(of: song) == [.crashLeft, .splash, nil])
    }

    @Test("[SR-99dc5e/AK-pbr3] keeps the drum of a key also if the song was open when its drum map came")
    func keepsDrumInOpenSong() async throws {
        let song: LibrarySong.ID = try await takeSong()
        let opened: SongShelf.OpenedSong = try await cloud.shelf.open(song)
        let session: PracticeSession = .init(song: opened.song, record: opened.record, settings: .standard)
        try await take(version: 0, as: "Album/Kit.AD2Map")

        try cloud.shelf.save(session, of: song)
        try setDrum(.crashLeft, of: song)
        try await take(version: 1, as: "Album/Kit.AD2Map")

        #expect(try drums(of: song) == [.crashLeft, .crashRight, .kick])
    }

    @Test(
        "[SR-99dc5e/AK-pbr3] keeps the drum of a key that the drummer set before an update of the app",
        arguments: ["Album/Kit.AD2Map", "Kit.AD2Map"]
    )
    func keepsDrumAfterUpdate(path: String) async throws {
        try cloud.write(Self.maps[0], to: path)
        let song: LibrarySong.ID = try await takeSong()
        try setDrum(.crashLeft, of: song)
        let keeper: FolderKeeper = try updateApp(with: song)

        // iCloud has taken the drum map off the iPhone, so the app has to fetch it first.
        var fetched: [String] = []
        await keeper.take(try await cloud.lookWithoutFiles { places in fetched += places.map(\.path) })
        await keeper.finish()
        #expect(fetched == [path])
        await keeper.take(try await cloud.look())
        await keeper.finish()
        try cloud.write(Self.maps[1], to: path)
        await keeper.take(try await cloud.look())
        await keeper.finish()

        #expect(try drums(of: song) == [.crashLeft, .crashRight, .kick])
    }

    @Test("[SR-99dc5e/AK-pbr3] works after an update of the app also beside a song that it cannot read")
    func skipsDamagedSongAfterUpdate() async throws {
        try cloud.write(Self.maps[0], to: "Album/Kit.AD2Map")
        let song: LibrarySong.ID = try await takeSong()
        let keeper: FolderKeeper = try updateApp(with: song)
        try Data([0]).write(to: cloud.storedFile("songs/\(song.uuidString)/record.json"))

        await keeper.take(try await cloud.look())
        await keeper.finish()

        #expect(keeper.problem == nil)
        #expect(try storedMemory().knowsMapSources)
    }

    @Test("[SR-99dc5e/AK-xtxr] takes a new version that comes together with an update of the app")
    func takesVersionAfterUpdate() async throws {
        try cloud.write(Self.maps[0], to: "Album/Kit.AD2Map")
        let song: LibrarySong.ID = try await takeSong()
        let keeper: FolderKeeper = try updateApp(with: song)

        try cloud.write(Self.maps[1], to: "Album/Kit.AD2Map")
        await keeper.take(try await cloud.look())
        await keeper.finish()

        #expect(try drums(of: song) == [.crashRight, .crashRight, .kick])
    }

    @Test(
        "[SR-99dc5e/AK-xtxr] follows a new drum map if the old one was gone when the app was updated",
        arguments: ["Album/Kit.AD2Map", "Album/New.AD2Map"]
    )
    func followsMapAfterGap(path: String) async throws {
        try cloud.write(Self.maps[0], to: "Album/Kit.AD2Map")
        let song: LibrarySong.ID = try await takeSong()
        let keeper: FolderKeeper = try updateApp(with: song)
        try cloud.remove("Album/Kit.AD2Map")
        await keeper.take(try await cloud.look())
        await keeper.finish()

        try cloud.write(Self.maps[1], to: path)
        await keeper.take(try await cloud.look())
        await keeper.finish()

        #expect(try drums(of: song) == [.crashRight, .crashRight, .kick])
    }

    @Test(
        "[SR-99dc5e/AK-pbr3] keeps the drum of the drummer if the first list after an update is empty",
        arguments: ["Kit.AD2Map", "Album/Kit.AD2Map"]
    )
    func waitsForList(path: String) async throws {
        try cloud.write(Self.maps[0], to: path)
        let song: LibrarySong.ID = try await takeSong()
        try setDrum(.crashLeft, of: song)
        let keeper: FolderKeeper = try updateApp(with: song)
        let look: FolderLook = try await cloud.look()
        await keeper.take(FolderLook(files: [], source: look.source))
        await keeper.finish()
        await keeper.take(look)
        await keeper.finish()

        try cloud.write(Self.maps[1], to: path)
        await keeper.take(try await cloud.look())
        await keeper.finish()

        #expect(try drums(of: song) == [.crashLeft, .crashRight, .kick])
    }

    /// Starts the app with what an older version left, which did not keep which drum maps come from the folder.
    private func updateApp(with song: LibrarySong.ID) throws -> FolderKeeper {
        try cloud.shelf.change { library in library.folderDrumMap = nil }
        try cloud.shelf.change(song) { record in record.folderDrumMap = nil }
        var memory: FolderMemory = try storedMemory()
        memory.knowsMapSources = false
        try cloud.store.save(folderMemory: memory)
        return try cloud.restart(on: cloud.stage)
    }
}
