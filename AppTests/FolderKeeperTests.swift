import Foundation
import PracticeCore
import SongFolder
import Testing

@testable import ShedLight

/// Checks how the library follows the folder in iCloud Drive.
@Suite("Songs from the folder")
struct FolderKeeperTests {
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
    /// The bytes of a file that is no music.
    private static let noise: [UInt8] = [1, 2, 3]

    /// The folder and the library.
    private let cloud: CloudRehearsal

    /// Prepares an empty folder and an empty library.
    init() throws {
        cloud = try CloudRehearsal()
    }

    @Test("[SR-0cb152/AK-jkkk] takes the songs of an album and one that belongs to none")
    func takesNewSongs() async throws {
        try cloud.writeSong("Album/First")
        try cloud.writeSong("Album/Second")
        try cloud.writeSong("Single")

        try await cloud.sync()

        #expect(cloud.albums == ["Album": ["First", "Second"]])
        #expect(cloud.shelf.library.singles.map(\.title) == ["Single"])
        #expect(cloud.keeper.waiting.isEmpty)
        #expect(cloud.keeper.state == .open)
    }

    @Test("[SR-fbbd81/AK-v2h1] takes a new version and keeps the loops")
    func takesNewVersion() async throws {
        try cloud.writeSong("Album/Song")
        try await cloud.sync()
        let song: LibrarySong.ID = try #require(cloud.songs.first?.id)
        let opened: SongShelf.OpenedSong = try await cloud.shelf.open(song)
        let recording: Recording = try await cloud.shelf.recordings(of: song).band
        var session: PracticeSession = .init(song: opened.song, record: opened.record, settings: .standard)
        _ = session.handle(.addSectionStart(opened.song.practiceBars[2].range.lowerBound, name: "Break"))
        try cloud.shelf.save(session, of: song)

        try cloud.writeScore("Album/Song.mid", bars: Self.newBars, keys: [])
        try await cloud.sync()

        let again: SongShelf.OpenedSong = try await cloud.shelf.open(song)
        #expect(again.song.practiceBars.count == Self.newBars)
        #expect(try await cloud.shelf.recordings(of: song).band.left == recording.left)
        #expect(again.record.edits == session.record.edits)
        #expect(cloud.songs.map(\.id) == [song])
        #expect(cloud.stage.changes == [[song], [song]])
    }

    @Test("[SR-0cb152/AK-f4rn] does nothing when nothing has changed, also after a new start")
    func takesEachVersionOnce() async throws {
        try cloud.writeSong("Album/Song")
        try await cloud.sync()
        try await cloud.sync()
        #expect(cloud.stage.changes.count == 1)

        let next: TestStage = .init()
        let intake: FolderIntake = try .init(for: cloud.shelf, store: cloud.store, stage: next)
        let keeper: FolderKeeper = .init(intake: intake)
        await keeper.take(try await cloud.look())
        await keeper.finish()

        #expect(next.changes.isEmpty)
        #expect(cloud.songs.count == 1)
    }

    @Test("[SR-0cb152/AK-pdrt] [SR-fbd483/AK-x6p7] takes a song once if it could not save at first")
    func savesMemoryLater() async throws {
        let file: URL = cloud.storedFile("folder.json")
        // A folder in the place of the file lets no file be saved.
        try FileManager.default.createDirectory(at: file, withIntermediateDirectories: true)
        try cloud.writeSong("Song")
        try await cloud.sync()
        #expect(cloud.keeper.problem != nil)

        try FileManager.default.removeItem(at: file)
        try await cloud.sync()
        #expect(cloud.keeper.problem == nil)
        for ending: String in [".mid", ".wav"] {
            try cloud.move("Song\(ending)", to: "Other\(ending)")
        }
        // The app starts again.
        let intake: FolderIntake = try .init(for: cloud.shelf, store: cloud.store, stage: cloud.stage)
        let keeper: FolderKeeper = .init(intake: intake)
        await keeper.take(try await cloud.look())
        await keeper.finish()

        #expect(cloud.songs.map(\.title) == ["Other"])
    }

    @Test("[SR-6ca7dd/AK-j0t8] waits until the song has stopped")
    func waitsForSong() async throws {
        try cloud.writeSong("Song")
        cloud.stage.isPlaying = true
        await cloud.keeper.take(try await cloud.look())
        // A song that the app takes at once would come in while this one is read.
        _ = try await cloud.look()
        #expect(cloud.songs.isEmpty)

        cloud.stage.isPlaying = false
        await cloud.keeper.finish()

        #expect(cloud.songs.map(\.title) == ["Song"])
    }

    @Test("[SR-b96acc/AK-v5y7] takes no file that has changed since the last look")
    func skipsChangingFile() async throws {
        try cloud.writeSong("Song")
        try await cloud.sync()
        try cloud.writeScore("Song.mid", bars: Self.newBars, keys: [])
        let look: FolderLook = try await cloud.look()
        try cloud.writeScore("Song.mid", bars: Self.newBars * 2, keys: [])

        await cloud.keeper.take(look)
        await cloud.keeper.finish()
        #expect(try await cloud.barCount() == Self.bars)
        #expect(cloud.keeper.problem == nil)

        try await cloud.sync()
        #expect(try await cloud.barCount() == Self.newBars * 2)
    }

    @Test("[SR-7e4e84/AK-hpfg] takes the files for the song that the drummer imported before")
    func findsImportedSong() async throws {
        try await cloud.importSong("Song", from: nil)
        let song: LibrarySong.ID = try #require(cloud.songs.first?.id)
        try await cloud.practice(song)

        try cloud.writeSong("Album/Song")
        try cloud.writeScore("Album/Song.mid", bars: Self.newBars, keys: [])
        try await cloud.sync()

        #expect(cloud.songs.map(\.id) == [song])
        #expect(cloud.albums == ["Album": ["Song"]])
        #expect(try await cloud.barCount() == Self.newBars)
        #expect(try await cloud.isPracticed(song))
    }

    @Test("[SR-7e4e84/AK-wr7n] leaves an imported song of another album alone")
    func keepsImportedSong() async throws {
        try await cloud.importSong("Song", from: "Live")

        try cloud.writeSong("Album/Song")
        try await cloud.sync()

        #expect(cloud.albums == ["Album": ["Song"], "Live": ["Song"]])
    }

    @Test("[SR-24dfa5/AK-h4nn] moves the songs with their folder")
    func followsFolder() async throws {
        try cloud.writeSong("Old/First")
        try cloud.writeSong("Old/Second")
        try await cloud.sync()

        try cloud.move("Old", to: "New")
        try await cloud.sync()

        #expect(cloud.albums == ["New": ["First", "Second"]])
        #expect(cloud.songs.count == 2)
    }

    @Test("[SR-ca8487/AK-psm7] [SR-ca8487/AK-xtzm] waits for a better version of a damaged file")
    func refusesDamagedFile() async throws {
        try cloud.writeSong("Song")
        try cloud.write(Self.noise, to: "Song.mid")
        try await cloud.sync()
        #expect(cloud.songs.isEmpty)
        #expect(cloud.keeper.waiting.map(\.reason) == [.refused, .noScore])
        #expect(cloud.keeper.problem == nil)

        try cloud.writeScore("Song.mid", bars: Self.bars, keys: [])
        try await cloud.sync()

        #expect(cloud.songs.map(\.title) == ["Song"])
        #expect(cloud.keeper.waiting.isEmpty)
    }

    @Test("[SR-ca8487/AK-w418] [SR-fbd483/AK-mxbd] reads a damaged recording without a song once")
    func refusesDamagedIdea() async throws {
        try cloud.write(Self.noise, to: "Idea.wav")
        try await cloud.sync()
        #expect(cloud.keeper.waiting.map(\.reason) == [.refused])
        #expect(cloud.keeper.problem == nil)
        #expect(cloud.stage.problems.isEmpty)

        // The app listens to this one together with the others beside it, which make a song without it.
        try cloud.write(Self.noise + Self.noise, to: "Album/Thought.wav")
        let beats: Set<Int> = [0, 1, 2, 4, 5, 8, 9, 10, 11, 14, 17, 19, 20, 22]
        try cloud.writeStrokes(on: beats, to: "Album/Notes.mid", "Album/Take.wav")
        try await cloud.sync()
        #expect(cloud.albums == ["Album": ["Take"]])
        #expect(cloud.keeper.waiting.map(\.reason) == [.refused, .refused])

        let stage: TestStage = .init()
        let keeper: FolderKeeper = try cloud.restart(on: stage)
        var copies: Int = 0
        await keeper.take(try await cloud.look { copies += 1 })
        await keeper.finish()

        #expect(copies == 0)
        #expect(keeper.waiting.map(\.reason) == [.refused, .refused])
    }

    @Test("[SR-ca8487/AK-bnnp] keeps the recording of a song whose new recording is damaged")
    func refusesDamagedRecording() async throws {
        try cloud.writeSong("Song")
        try await cloud.sync()
        let song: LibrarySong.ID = try #require(cloud.songs.first?.id)
        let recording: Recording = try await cloud.shelf.recordings(of: song).band

        try cloud.write(Self.noise, to: "Song.wav")
        try cloud.writeScore("Song.mid", bars: Self.newBars, keys: [])
        try await cloud.sync()

        #expect(try await cloud.barCount() == Self.newBars)
        #expect(try await cloud.shelf.recordings(of: song).band.left == recording.left)
        #expect(cloud.keeper.waiting.map(\.place.path) == ["Song.wav"])
    }

    @Test("[SR-99dc5e/AK-kx0n] [SR-99dc5e/AK-xtxr] gives each song the drum map of its folder")
    func usesDrumMaps() async throws {
        for path: String in ["Single", "Album/Song", "Album/Inner/Deep"] {
            try cloud.writeSong(path)
            try cloud.writeScore("\(path).mid", bars: Self.bars, keys: [Self.unknownKey])
        }
        try await cloud.sync()
        #expect(try await cloud.firstDrums() == ["Single": .other, "Song": .other, "Deep": .other])

        try cloud.write(Self.drumMap, to: "Album/Kit.AD2Map")
        try cloud.writeSong("Album/Later")
        try cloud.writeScore("Album/Later.mid", bars: Self.bars, keys: [Self.unknownKey])
        try await cloud.sync()
        #expect(
            try await cloud.firstDrums()
                == ["Single": .other, "Song": .china, "Deep": .china, "Later": .china]
        )

        try cloud.write(Self.otherDrumMap, to: "Kit.AD2Map")
        try await cloud.sync()
        #expect(
            try await cloud.firstDrums()
                == ["Single": .crashRight, "Song": .china, "Deep": .china, "Later": .china]
        )
    }

    @Test("[SR-05a410/AK-b2s4] brings a deleted song back only when the drummer asks for it")
    func returnsDeletedSong() async throws {
        try cloud.writeSong("Song")
        try await cloud.sync()
        let song: LibrarySong.ID = try #require(cloud.songs.first?.id)
        let untouched: SongRecord = try cloud.shelf.record(of: song)
        try await cloud.practice(song)
        #expect(try cloud.shelf.record(of: song) != untouched)
        try cloud.shelf.remove(song)
        try await cloud.sync()
        #expect(cloud.songs.isEmpty)

        await cloud.keeper.takeAllSongs()
        await cloud.keeper.finish()

        #expect(cloud.songs.map(\.title) == ["Song"])
        let again: LibrarySong.ID = try #require(cloud.songs.first?.id)
        #expect(try cloud.shelf.record(of: again) == untouched)
    }

    @Test("[SR-67a6b3/AK-cm1s] [SR-67a6b3/AK-mgf6] names the songs with keys that have no drum")
    func namesSongsWithUnknownKeys() async throws {
        try cloud.writeSong("Clear")
        try cloud.writeSong("Puzzle")
        try cloud.writeScore("Puzzle.mid", bars: Self.bars, keys: [Self.unknownKey])
        try await cloud.sync()
        #expect(await cloud.keeper.songsWithUnknownKeys().map(\.title) == ["Puzzle"])

        let map: DrumMap = .generalMIDI.assigning(.china, toKey: Self.unknownKey)
        try cloud.shelf.change { library in library.drumMap = map }

        #expect(await cloud.keeper.songsWithUnknownKeys().isEmpty)
    }

    @Test("[SR-344a74/AK-w2th] knows that iCloud Drive is off")
    func losesFolder() async throws {
        try cloud.writeScore("Song.mid", bars: Self.bars, keys: [])
        try await cloud.sync()
        #expect(cloud.keeper.waiting.map(\.reason) == [.noRecording])
        #expect(cloud.keeper.summary == "1 file waiting")

        cloud.keeper.loseFolder()

        #expect(cloud.keeper.state == .missing)
        #expect(cloud.keeper.waiting.isEmpty)
        #expect(cloud.keeper.summary == "Off")
    }
}
