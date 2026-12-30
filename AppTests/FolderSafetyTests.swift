import PracticeCore
import SongFolder
import Testing

@testable import ShedLight

/// Checks that the folder takes nothing away that the drummer decided, and gives no file to the wrong song.
@Suite("Folder and drummer")
struct FolderSafetyTests {
    /// The number of bars of each new song in the folder.
    private static let bars: Int = 8
    /// The number of bars after a change of the song.
    private static let newBars: Int = 12
    /// A key that the map of General MIDI does not know.
    private static let unknownKey: UInt8 = 60
    /// Drum maps that give this key a china or a splash.
    private static let maps: [[UInt8]] = ["69", "38"].map { drum in .init("MAP_KeyMap_060 = \(drum)".utf8) }

    /// The folder and the library.
    private let cloud: CloudRehearsal

    /// Prepares an empty folder and an empty library.
    init() throws {
        cloud = try CloudRehearsal()
    }

    @Test("[SR-0cb152/AK-bhxb] asks iCloud for the files of a new song that are not on the iPhone")
    func fetchesNewSong() async throws {
        try cloud.writeSong("Song")
        var fetched: Set<String> = []

        await cloud.keeper.take(
            try await cloud.lookWithoutFiles { places in fetched.formUnion(places.map(\.fileName)) }
        )
        await cloud.keeper.finish()

        #expect(fetched == ["Song.mid", "Song.wav"])
        #expect(cloud.songs.isEmpty)
    }

    /// Looks into the folder after iCloud has taken only the drum maps off the iPhone.
    private func lookWithoutDrumMaps(
        _ fetched: @escaping @MainActor ([FilePlace]) -> Void
    ) async throws -> FolderLook {
        let look: FolderLook = try await cloud.look()
        let files: [FolderFile] = look.files.map { file in
            FolderFile(
                place: file.place,
                kind: file.kind,
                version: file.version,
                isHere: file.kind != .drumMap
            )
        }
        return FolderLook(files: files, source: AskedSource(source: look.source, fetched: fetched))
    }

    @Test("[SR-99dc5e/AK-kgpc] asks iCloud for a drum map that the iPhone has lost when a new song needs it")
    func fetchesDrumMap() async throws {
        try cloud.write(Self.maps[0], to: "Album/Kit.AD2Map")
        try cloud.writeSong("Album/Song")
        try await cloud.sync()
        try cloud.writeSong("Album/Later")

        var fetched: Set<String> = []
        await cloud.keeper.take(
            try await lookWithoutDrumMaps { places in fetched.formUnion(places.map(\.path)) }
        )
        await cloud.keeper.finish()

        #expect(fetched == ["Album/Kit.AD2Map"])
        #expect(cloud.songs.map(\.title) == ["Song"])

        try await cloud.sync()
        let later: LibrarySong.ID = try #require(cloud.songs.first { song in song.title == "Later" }?.id)
        #expect(try cloud.shelf.record(of: later).drumMap != nil)
    }

    @Test("[SR-24dfa5/AK-gkc3] moves only the song whose files the drummer moved")
    func movesOneSong() async throws {
        try cloud.writeSong("Old/First")
        try cloud.writeSong("Old/Second")
        try await cloud.sync()

        // The app sees no hidden file.
        try cloud.write([], to: "New/.folder")
        try cloud.move("Old/First.mid", to: "New/First.mid")
        try cloud.move("Old/First.wav", to: "New/First.wav")
        try await cloud.sync()

        #expect(cloud.albums == ["Old": ["Second"], "New": ["First"]])
    }

    @Test("[SR-24dfa5/AK-ngzd] leaves a song in the album that the drummer chose when its folder is renamed")
    func keepsChosenAlbum() async throws {
        try cloud.writeSong("Old/First")
        try cloud.writeSong("Old/Second")
        try await cloud.sync()
        let song: LibrarySong.ID = try #require(cloud.songs.first { song in song.title == "First" }?.id)
        try cloud.shelf.change { library in library.move(song, toAlbumNamed: "Mine") }

        try cloud.move("Old", to: "New")
        try await cloud.sync()

        #expect(cloud.albums == ["Mine": ["First"], "New": ["Second"]])
    }

    @Test("[SR-99dc5e/AK-xtxr] leaves the drum map of an inner folder when the outer one gets another")
    func keepsInnerDrumMap() async throws {
        for path: String in ["Album/Song", "Album/Inner/Deep"] {
            try cloud.writeSong(path)
            try cloud.writeScore("\(path).mid", bars: Self.bars, keys: [Self.unknownKey])
        }
        try cloud.write(Self.maps[0], to: "Album/Inner/Kit.AD2Map")
        try await cloud.sync()
        let inner: DrumInstrument? = try await cloud.firstDrums()["Deep"]

        try cloud.write(Self.maps[1], to: "Album/Kit.AD2Map")
        try await cloud.sync()

        #expect(try await cloud.firstDrums()["Deep"] == inner)
        #expect(try await cloud.firstDrums()["Song"] != inner)
        #expect(try await cloud.firstDrums()["Song"] != .other)
    }

    @Test("[SR-99dc5e/AK-th77] leaves a song that the drummer has added its own drum map when its files come")
    func keepsDrumMapOfAddedSong() async throws {
        try await cloud.importSong("Song", from: "Album")
        let song: LibrarySong.ID = try #require(cloud.songs.first?.id)
        let own: DrumMap = .generalMIDI.assigning(.crashLeft, toKey: Self.unknownKey)
        try cloud.shelf.setDrumMap(own, of: song)

        try cloud.write(Self.maps[0], to: "Album/Kit.AD2Map")
        try cloud.writeSong("Album/Song")
        try cloud.writeScore("Album/Song.mid", bars: Self.newBars, keys: [Self.unknownKey])
        try await cloud.sync()

        #expect(cloud.songs.map(\.id) == [song])
        #expect(try await cloud.barCount() == Self.newBars)
        #expect(try cloud.shelf.record(of: song).drumMap == own)
    }

    @Test("[SR-0cb152/AK-nwbr] keeps songs with the same name apart that lie in two folders of one album")
    func keepsSameFoldersApart() async throws {
        try cloud.writeSong("Live/One/Song")
        try cloud.writeSong("Live/Two/Song")
        try cloud.writeScore("Live/Two/Song.mid", bars: Self.newBars, keys: [])

        try await cloud.sync()

        #expect(cloud.albums == ["Live": ["Song", "Song 2"]])
        #expect(cloud.keeper.waiting.isEmpty)
    }

    @Test("[SR-9930eb/AK-jm4z] takes two files with the same name from two folders for one song")
    func takesFilesWithSameName() async throws {
        try cloud.writeSong("Album/Song")
        try cloud.writeSong("One/Take")
        try cloud.move("One/Take.mid", to: "Album/Else.mid")
        try cloud.write(WAVFile.bytes(clicks: [1, 2, 4], duration: 16), to: "Two/Take.wav")
        try await cloud.sync()
        let song: LibrarySong.ID = try #require(cloud.songs.first?.id)
        let files: [String: FolderFile] = .init(
            uniqueKeysWithValues: cloud.keeper.unplaced.map { file in (file.place.path, file) }
        )

        let choice: SongChange = .init(
            [.band: try #require(files["One/Take.wav"]), .drums: try #require(files["Two/Take.wav"])],
            for: song
        )
        await cloud.keeper.take(choice)
        await cloud.keeper.finish()

        #expect(cloud.stage.problems.isEmpty)
        #expect(cloud.keeper.problem == nil)
        #expect(cloud.shelf.hasDrumRecording(song))
    }

    /// Puts two MIDI files into the folder that belong to no song for sure, and returns them with their only song.
    private func prepareChoice() async throws -> (files: [FolderFile], song: LibrarySong.ID) {
        try cloud.writeSong("Album/Song")
        try await cloud.sync()
        try cloud.writeScore("Idea.mid", bars: Self.newBars, keys: [])
        try cloud.writeScore("Thought.mid", bars: Self.newBars * 2, keys: [])
        try await cloud.sync()
        let files: [FolderFile] = cloud.keeper.unplaced
            .sorted { one, other in one.place.path < other.place.path }
        #expect(files.map(\.place.path) == ["Idea.mid", "Thought.mid"])
        return (files, try #require(cloud.songs.first?.id))
    }

    @Test("[SR-9930eb/AK-btz5] follows only the last of two decisions that contradict each other")
    func followsLastDecision() async throws {
        let (files, song): ([FolderFile], LibrarySong.ID) = try await prepareChoice()
        cloud.stage.isPlaying = true
        await cloud.keeper.take(SongChange([.score: files[1]], for: song))
        await cloud.keeper.take(SongChange([.score: files[0]], for: song))
        let changeCount: Int = cloud.stage.changes.count
        cloud.stage.isPlaying = false
        await cloud.keeper.finish()

        #expect(try await cloud.barCount() == Self.newBars)
        #expect(cloud.stage.changes.count == changeCount + 1)
    }

    @Test("[SR-9930eb/AK-rm9y] asks no more about a file once the drummer has answered, also in a song")
    func asksOnce() async throws {
        try cloud.writeSong("Album/Song")
        try cloud.writeSong("Bounce")
        try cloud.move("Bounce.mid", to: "Album/Else.mid")
        try await cloud.sync()
        let suggestion: SongChange = try #require(cloud.keeper.suggestions.first)

        cloud.stage.isPlaying = true
        await cloud.keeper.take(suggestion)
        #expect(cloud.keeper.suggestions.isEmpty)

        cloud.stage.isPlaying = false
        await cloud.keeper.finish()
    }

    @Test("[SR-24dfa5/AK-q8gr] leaves a song its name when the drummer gives it files with other names")
    func keepsNameAfterDecision() async throws {
        let song: LibrarySong.ID = try await prepareChoice().song
        try cloud.writeSong("Bounce")
        try cloud.move("Bounce.mid", to: "Album/Else.mid")
        try await cloud.sync()
        let files: [String: FolderFile] = .init(
            uniqueKeysWithValues: cloud.keeper.unplaced.map { file in (file.place.path, file) }
        )
        let choice: SongChange = .init(
            [.score: try #require(files["Idea.mid"]), .band: try #require(files["Bounce.wav"])],
            for: song
        )
        await cloud.keeper.take(choice)
        await cloud.keeper.finish()

        #expect(cloud.songs.map(\.title) == ["Song"])
        #expect(cloud.songs.map(\.fileName) == ["Song"])
        #expect(try await cloud.barCount() == Self.newBars)
    }
}
