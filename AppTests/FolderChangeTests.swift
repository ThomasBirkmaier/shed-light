import PracticeCore
import SongFolder
import Testing

@testable import ShedLight

/// Checks that the folder in iCloud Drive and the hands of the drummer do not get in the way of each other.
@Suite("Songs from the folder beside the changes of the drummer")
struct FolderChangeTests {
    /// The number of bars of each new song in the folder.
    private static let bars: Int = 8
    /// The number of bars after a change of the song.
    private static let newBars: Int = 12
    /// A key that the map of General MIDI does not know.
    private static let unknownKey: UInt8 = 60
    /// A drum map that gives this key a drum.
    private static let drumMap: [UInt8] = .init("MAP_KeyMap_060 = 69".utf8)
    /// A drum map that gives this key another drum.
    private static let otherDrumMap: [UInt8] = .init("MAP_KeyMap_060 = 36".utf8)

    /// The folder and the library.
    private let cloud: CloudRehearsal

    /// Prepares an empty folder and an empty library.
    init() throws {
        cloud = try CloudRehearsal()
    }

    @Test("[SR-6ca7dd/AK-j0t8] [SR-6ca7dd/AK-rrb9] reads no file while a song plays")
    func waitsForSong() async throws {
        try cloud.writeSong("Song")
        try cloud.writeSong("Next")
        let stage: TestStage = cloud.stage
        var copyCount: Int = 0
        let look: FolderLook = try await cloud.look {
            #expect(!stage.isPlaying)
            copyCount += 1
        }
        cloud.stage.isPlaying = true
        await cloud.keeper.take(look)
        _ = try await cloud.look()
        #expect(copyCount == 0)

        cloud.stage.isPlaying = false
        await cloud.keeper.finish()

        #expect(copyCount == look.files.count)
        #expect(cloud.songs.count == 2)
    }

    @Test("[SR-05a410/AK-wbk4] leaves a song out that the drummer deletes while the app reads its new files")
    func leavesDeletedSong() async throws {
        try cloud.writeSong("Song")
        try await cloud.sync()
        try cloud.writeScore("Song.mid", bars: Self.newBars, keys: [])

        let shelf: SongShelf = cloud.shelf
        await cloud.keeper.take(
            try await cloud.look {
                for song: LibrarySong in shelf.library.songs {
                    #expect(throws: Never.self) { try shelf.remove(song.id) }
                }
            }
        )
        await cloud.keeper.finish()
        try await cloud.sync()

        #expect(cloud.songs.isEmpty)
        #expect(cloud.keeper.waiting.map(\.reason) == [.deleted, .deleted])
    }

    @Test("[SR-05a410/AK-v9hz] leaves all recordings of a deleted song out")
    func leavesNeedlessRecording() async throws {
        try cloud.write(MP3File.bytes(title: "Song", album: "Live", track: "1"), to: "Song no drums.mp3")
        try cloud.writeSong("Song")
        try await cloud.sync()
        #expect(cloud.keeper.waiting.map(\.reason) == [.surplus])

        let song: LibrarySong.ID = try #require(cloud.songs.first?.id)
        try cloud.shelf.remove(song)
        await cloud.keeper.leaveOut(song)
        try await cloud.sync()

        #expect(cloud.songs.isEmpty)
        #expect(cloud.keeper.waiting.map(\.reason) == [.deleted, .deleted, .deleted])
    }

    @Test("[SR-05a410/AK-ygbm] leaves a song out that the drummer deletes before its new files are read")
    func leavesSongWithNewFiles() async throws {
        try cloud.writeSong("Song")
        try await cloud.sync()
        try cloud.writeScore("Song.mid", bars: Self.newBars, keys: [])
        cloud.stage.isPlaying = true
        await cloud.keeper.take(try await cloud.look())

        let song: LibrarySong.ID = try #require(cloud.songs.first?.id)
        try cloud.shelf.remove(song)
        await cloud.keeper.leaveOut(song)
        cloud.stage.isPlaying = false
        await cloud.keeper.finish()

        #expect(cloud.songs.isEmpty)
        #expect(cloud.keeper.waiting.map(\.reason) == [.deleted, .deleted])
    }

    @Test(
        "[SR-9930eb/AK-k0dh] gives a good recording back if its song goes while the app reads it",
        arguments: [0, 100, 300]
    )
    func returnsRecordingOfDeletedSong(milliseconds: Int) async throws {
        try cloud.writeSong("Album/Song")
        try cloud.write(WAVFile.bytes(clicks: [1], duration: 40), to: "Bounce.wav")
        try await cloud.sync()
        let song: LibrarySong.ID = try #require(cloud.songs.first?.id)
        let file: FolderFile = try #require(cloud.keeper.unplaced.first)
        let (keeper, shelf): (FolderKeeper, SongShelf) = (cloud.keeper, cloud.shelf)
        let stage: TestStage = cloud.stage
        var deletion: Task<Void, any Error>?
        stage.isPlaying = true
        await keeper.take(
            try await cloud.look {
                if deletion == nil {
                    // Another song plays, so the recording cannot come in before the deletion.
                    stage.isPlaying = true
                    deletion = Task {
                        defer { stage.isPlaying = false }
                        try await Task.sleep(for: .milliseconds(milliseconds))
                        try shelf.remove(song)
                        await keeper.leaveOut(song)
                    }
                }
            }
        )
        await keeper.take(SongChange([.band: file], for: song))
        stage.isPlaying = false
        await keeper.finish()
        try await deletion?.value
        await keeper.finish()

        #expect(cloud.songs.isEmpty)
        #expect(keeper.unplaced.map(\.place.path) == ["Bounce.wav"])
    }

    @Test("[SR-05a410/AK-qwk6] leaves a song out that the drummer deletes before the app has seen the folder")
    func leavesSongBeforeFirstLook() async throws {
        try cloud.writeSong("Song")
        try await cloud.sync()
        try cloud.writeScore("Song.mid", bars: Self.newBars, keys: [])
        // The app starts again.
        let intake: FolderIntake = try .init(for: cloud.shelf, store: cloud.store, stage: cloud.stage)
        let keeper: FolderKeeper = .init(intake: intake)

        let song: LibrarySong.ID = try #require(cloud.songs.first?.id)
        try cloud.shelf.remove(song)
        await keeper.leaveOut(song)
        #expect(keeper.state == .unknown)
        await keeper.take(try await cloud.look())
        await keeper.finish()

        #expect(cloud.songs.isEmpty)
        #expect(keeper.waiting.map(\.reason) == [.deleted, .deleted])
    }

    @Test("[SR-7e4e84/AK-fjr5] gives its new files to a song that the drummer imports while they wait")
    func findsSongImportedMeanwhile() async throws {
        try cloud.writeSong("Song")
        try cloud.writeScore("Song.mid", bars: Self.newBars, keys: [])
        let stage: TestStage = cloud.stage
        var hasStarted: Bool = false
        await cloud.keeper.take(
            try await cloud.look {
                stage.isPlaying = !hasStarted || stage.isPlaying
                hasStarted = true
            }
        )
        while !stage.isAwaited {
            try await Task.sleep(for: .milliseconds(1))
        }
        try await cloud.importSong("Song", from: nil)
        let song: LibrarySong.ID = try #require(cloud.songs.first?.id)

        stage.isPlaying = false
        await cloud.keeper.finish()

        #expect(cloud.songs.map(\.id) == [song])
        #expect(try await cloud.barCount() == Self.newBars)
    }

    @Test("[SR-7e4e84/AK-tj7t] leaves an imported song of an album alone when files come at the top")
    func keepsSongOfAlbum() async throws {
        try await cloud.importSong("Song", from: "Live")

        try cloud.writeSong("Song")
        try await cloud.sync()

        #expect(cloud.albums == ["Live": ["Song"]])
        #expect(cloud.shelf.library.singles.map(\.title) == ["Song"])
    }

    @Test("[SR-99dc5e/AK-fhhm] gives a song the drum map of the folder that it moves into")
    func givesDrumMapToMovedSong() async throws {
        try cloud.write(Self.drumMap, to: "Album/Kit.AD2Map")
        try cloud.writeSong("Album/First")
        try cloud.writeSong("Second")
        try cloud.writeScore("Second.mid", bars: Self.bars, keys: [Self.unknownKey])
        try await cloud.sync()
        #expect(try await cloud.firstDrums()["Second"] == .other)

        try cloud.move("Second.mid", to: "Album/Second.mid")
        try cloud.move("Second.wav", to: "Album/Second.wav")
        try await cloud.sync()

        #expect(cloud.albums == ["Album": ["First", "Second"]])
        #expect(try await cloud.firstDrums()["Second"] == .china)
        let song: LibrarySong? = cloud.songs.first { song in song.title == "Second" }
        #expect(cloud.stage.changes.last == Set([song?.id].compactMap(\.self)))
    }

    @Test(
        "[SR-99dc5e/AK-qrk2] gives a song the drum map of the inner folder that it moves into",
        arguments: ["Song", "Album/Song"]
    )
    func givesDrumMapOfInnerFolder(start: String) async throws {
        try cloud.write(Self.drumMap, to: "Album/Inner/Kit.AD2Map")
        try cloud.write(Self.otherDrumMap, to: "Album/Kit.AD2Map")
        try await cloud.sync()
        // The song has no drum map of its own, as if it had come in before those.
        try cloud.writeSong(start)
        try cloud.writeScore("\(start).mid", bars: Self.bars, keys: [Self.unknownKey])
        try await cloud.sync()
        let song: LibrarySong.ID = try #require(cloud.songs.first?.id)
        try cloud.shelf.setDrumMap(nil, of: song)

        for ending: String in ["mid", "wav"] {
            try cloud.move("\(start).\(ending)", to: "Album/Inner/Song.\(ending)")
        }
        try await cloud.sync()

        #expect(try await cloud.firstDrums() == ["Song": .china])
        #expect(cloud.albums == ["Album": ["Song"]])
    }

    @Test("[SR-99dc5e/AK-bnjc] gives the songs of a folder the drum map that moves into it")
    func givesMovedDrumMap() async throws {
        for path: String in ["Wrong/Kit.AD2Map", "Mine/Kit.AD2Map"] {
            try cloud.write(path.hasPrefix("Mine") ? Self.otherDrumMap : Self.drumMap, to: path)
        }
        for path: String in ["Right/Song", "Mine/Own"] {
            try cloud.writeSong(path)
            try cloud.writeScore("\(path).mid", bars: Self.bars, keys: [Self.unknownKey])
        }
        try await cloud.sync()
        #expect(try await cloud.firstDrums() == ["Song": .other, "Own": .crashRight])

        try cloud.move("Wrong/Kit.AD2Map", to: "Right/Kit.AD2Map")
        try await cloud.sync()
        #expect(try await cloud.firstDrums() == ["Song": .china, "Own": .crashRight])

        // A song keeps the drum map that it has, because the drummer can have changed it in the app.
        try cloud.move("Right/Kit.AD2Map", to: "Mine/Second.AD2Map")
        try await cloud.sync()
        #expect(try await cloud.firstDrums() == ["Song": .china, "Own": .crashRight])
    }

    @Test("[SR-99dc5e/AK-rscw] gives a new song the drum map that the app can read beside a damaged one")
    func givesReadableDrumMap() async throws {
        try cloud.write(Self.drumMap, to: "Album/Good.AD2Map")
        try cloud.export([0], to: "Album/Damaged.AD2Map")
        try await cloud.sync()

        try cloud.writeSong("Album/Song")
        try cloud.writeScore("Album/Song.mid", bars: Self.bars, keys: [Self.unknownKey])
        try await cloud.sync()

        #expect(try await cloud.firstDrums() == ["Song": .china])
        #expect(cloud.keeper.waiting.map(\.place.path) == ["Album/Damaged.AD2Map"])
    }

    @Test("[SR-99dc5e/AK-s8ym] takes a drum map for all songs when it moves to the top")
    func takesDrumMapAtNewPlace() async throws {
        try cloud.write(Self.drumMap, to: "Album/Kit.AD2Map")
        try cloud.writeSong("Album/First")
        try cloud.writeSong("Second")
        try cloud.writeScore("Second.mid", bars: Self.bars, keys: [Self.unknownKey])
        try await cloud.sync()
        #expect(try await cloud.firstDrums()["Second"] == .other)

        try cloud.move("Album/Kit.AD2Map", to: "Kit.AD2Map")
        try await cloud.sync()

        #expect(try await cloud.firstDrums()["Second"] == .china)
    }
}
