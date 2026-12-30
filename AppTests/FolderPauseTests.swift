import PracticeCore
import Testing

@testable import ShedLight

/// Checks that the folder leaves the library and the processor alone while a song plays.
@Suite("Folder while a song plays")
struct FolderPauseTests {
    /// The number of bars of each new song in the folder.
    private static let bars: Int = 8
    /// A key that the map of General MIDI does not know.
    private static let unknownKey: UInt8 = 60
    /// A drum map that gives this key a china.
    private static let map: [UInt8] = .init("MAP_KeyMap_060 = 69".utf8)

    /// The folder and the library.
    private let cloud: CloudRehearsal

    /// Prepares an empty folder and an empty library.
    init() throws {
        cloud = try CloudRehearsal()
    }

    /// Ends the song whenever the library waits for its end, and notes something just before.
    private func watchWaits(_ note: @escaping () -> Void) {
        let stage: TestStage = cloud.stage
        stage.whenAwaited = { [weak stage] in
            note()
            stage?.isPlaying = false
        }
    }

    @Test("[SR-6ca7dd/AK-rrb9] reads no other song while one plays that has just come in")
    func waitsBetweenSongs() async throws {
        try cloud.writeSong("First")
        try cloud.writeSong("Second")
        let stage: TestStage = cloud.stage
        stage.whenRefreshed = { [weak stage] in stage?.isPlaying = true }
        var wasPlaying: [Bool] = []
        watchWaits {
            // The drummer stops the song.
        }

        await cloud.keeper.take(try await cloud.look { wasPlaying.append(stage.isPlaying) })
        await cloud.keeper.finish()

        #expect(!wasPlaying.contains(true))
        #expect(cloud.songs.count == 2)
    }

    @Test("[SR-6ca7dd/AK-rrb9] compares no renamed file while a song plays")
    func comparesInPause() async throws {
        try cloud.writeSong("Moon")
        try await cloud.sync()
        for ending: String in ["mid", "wav"] {
            try cloud.move("Moon.\(ending)", to: "Luna.\(ending)")
        }
        let stage: TestStage = cloud.stage
        stage.isPlaying = true
        var wasPlaying: [Bool] = []
        watchWaits {
            // The drummer stops the song.
        }

        await cloud.keeper.take(try await cloud.look { wasPlaying.append(stage.isPlaying) })
        await cloud.keeper.finish()

        #expect(wasPlaying == [false, false])
        #expect(cloud.songs.map(\.title) == ["Luna"])
    }

    @Test("[SR-6ca7dd/AK-j0t8] gives the songs a drum map only when no song plays")
    func waitsWithDrumMap() async throws {
        try cloud.writeSong("Song")
        try cloud.writeScore("Song.mid", bars: Self.bars, keys: [Self.unknownKey])
        try await cloud.sync()
        try cloud.write(Self.map, to: "Kit.AD2Map")
        let (shelf, stage): (SongShelf, TestStage) = (cloud.shelf, cloud.stage)
        var hadMap: [Bool] = []
        watchWaits { hadMap.append(shelf.library.drumMap.instruments[Self.unknownKey] != nil) }

        await cloud.keeper.take(try await cloud.look { stage.isPlaying = true })
        await cloud.keeper.finish()

        #expect(hadMap == [false])
        #expect(shelf.library.drumMap.instruments[Self.unknownKey] == .china)
    }

    @Test("[SR-6ca7dd/AK-j0t8] gives a song the drum map of its new folder only when no song plays")
    func waitsWithDrumMapOfNewFolder() async throws {
        try cloud.writeSong("Song")
        try await cloud.sync()
        let song: LibrarySong.ID = try #require(cloud.songs.first?.id)
        try cloud.write(Self.map, to: "Album/Kit.AD2Map")
        for ending: String in ["mid", "wav"] {
            try cloud.move("Song.\(ending)", to: "Album/Song.\(ending)")
        }
        let (shelf, stage): (SongShelf, TestStage) = (cloud.shelf, cloud.stage)
        var hadMap: [Bool] = []
        watchWaits { hadMap.append((try? shelf.record(of: song).drumMap) != nil) }

        await cloud.keeper.take(try await cloud.look { stage.isPlaying = stage.isPlaying || hadMap.isEmpty })
        await cloud.keeper.finish()

        #expect(hadMap == [false])
        #expect(try shelf.record(of: song).drumMap != nil)
        #expect(cloud.albums == ["Album": ["Song"]])
    }

    @Test("[SR-6ca7dd/AK-rrb9] listens to no other recording while a song plays")
    func waitsBetweenRecordings() async throws {
        try cloud.writeSong("Album/Song")
        try await cloud.sync()
        for (name, click): (String, Double) in [("Idea", 1), ("Thought", 2)] {
            try cloud.write(WAVFile.bytes(clicks: [click], duration: 16), to: "\(name).wav")
        }
        let stage: TestStage = cloud.stage
        var wasPlaying: [Bool] = []
        watchWaits {
            // The drummer stops the song.
        }

        await cloud.keeper.take(
            try await cloud.look {
                wasPlaying.append(stage.isPlaying)
                stage.isPlaying = true
            }
        )
        await cloud.keeper.finish()

        #expect(wasPlaying == [false, false])
    }

    @Test("[SR-05a410/AK-wbk4] leaves a song out that the drummer deletes while its new files wait")
    func leavesDeletedSong() async throws {
        try cloud.writeSong("Song")
        try await cloud.sync()
        let song: LibrarySong.ID = try #require(cloud.songs.first?.id)
        try cloud.writeScore("Song.mid", bars: Self.bars + 1, keys: [])
        let (shelf, stage): (SongShelf, TestStage) = (cloud.shelf, cloud.stage)
        watchWaits { #expect(throws: Never.self) { try shelf.remove(song) } }

        await cloud.keeper.take(try await cloud.look { stage.isPlaying = true })
        await cloud.keeper.finish()

        #expect(cloud.songs.isEmpty)
    }
}
