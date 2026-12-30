import PracticeCore
import SongFolder
import Testing

@testable import ShedLight

/// Checks what the app suggests for files without a song and what it makes of the answer.
@Suite("Suggestions for files in the folder")
struct FolderSuggestionTests {
    /// The number of bars of the songs, and that after a change.
    private static let bars: Int = 8
    private static let newBars: Int = 12

    /// The folder and the library.
    private let cloud: CloudRehearsal

    /// Prepares a folder with a song that is in the library.
    init() async throws {
        cloud = try CloudRehearsal()
        try cloud.writeSong("Album/Song")
        try await cloud.sync()
    }

    @Test("[SR-9930eb/AK-smth] [SR-9930eb/AK-tw7r] suggests the song with the length of the file")
    func suggestsByLength() async throws {
        let song: LibrarySong.ID = try #require(cloud.songs.first?.id)
        try cloud.writeSong("Bounce")
        try cloud.move("Bounce.mid", to: "Album/Else.mid")

        try await cloud.sync()

        #expect(cloud.keeper.unplaced.map(\.place.path) == ["Album/Else.mid", "Bounce.wav"])
        #expect(cloud.keeper.suggestions.map(\.song) == [song])
        let suggestion: SongChange = try #require(cloud.keeper.suggestions.first)
        #expect(suggestion.fileNames == "Bounce.wav")
        #expect(suggestion.question(in: cloud.shelf.library) == "Use as the recording for “Song”?")
        #expect(suggestion.files.keys.map(\.self) == [.band])
        #expect(cloud.songs.count == 1)
    }

    @Test("[SR-9930eb/AK-tw7r] compares the recordings, also if the MIDI file of the song goes on longer")
    func comparesRecordings() async throws {
        let duration: Double = 14
        try cloud.writeScore("Live/Long.mid", bars: Self.newBars, keys: [])
        try cloud.write(WAVFile.bytes(clicks: [], duration: duration), to: "Live/Long.wav")
        try cloud.write(WAVFile.bytes(clicks: [], duration: duration), to: "Bounce.wav")

        try await cloud.sync()

        let suggestion: SongChange = try #require(cloud.keeper.suggestions.first)
        #expect(suggestion.question(in: cloud.shelf.library) == "Use as the recording for “Long”?")
    }

    @Test("[SR-9930eb/AK-q7by] makes one song of a suggestion and leaves the other recording")
    func makesOneSong() async throws {
        try cloud.writeScore("Inst.mid", bars: Self.newBars, keys: [])
        try cloud.write(WAVFile.bytes(clicks: [], duration: 14), to: "Moon wo Drums.wav")
        try cloud.write(WAVFile.bytes(clicks: [1], duration: 14), to: "Moon.wav")
        try await cloud.sync()
        #expect(cloud.songs.count == 1)

        await cloud.keeper.take(try #require(cloud.keeper.suggestions.first))
        await cloud.keeper.finish()

        #expect(cloud.songs.count == 2)
        #expect(cloud.keeper.waiting.map(\.place.path) == ["Moon.wav"])
        try await cloud.sync()
        #expect(cloud.songs.count == 2)
    }

    @Test("[SR-9930eb/AK-bbst] says which recording it takes for the drums of a new song")
    func namesDrums() async throws {
        try cloud.writeScore("Mon.mid", bars: Self.newBars, keys: [])
        try cloud.write(WAVFile.bytes(clicks: [], duration: 14), to: "Moon.wav")
        try cloud.write(WAVFile.bytes(clicks: [], duration: 14), to: "Moon Drums.wav")

        try await cloud.sync()

        let suggestion: SongChange = try #require(cloud.keeper.suggestions.first)
        let question: String = suggestion.question(in: cloud.shelf.library)
        #expect(question == "New song “Moon” with “Moon Drums.wav” as the drums?")
    }

    @Test("[SR-9930eb/AK-s2tc] follows the drummer before it listens to the next recording")
    func followsBeforeListening() async throws {
        let song: LibrarySong.ID = try #require(cloud.songs.first?.id)
        let names: [String] = ["First.wav", "Second.wav", "Third.wav"]
        for (index, name): (Int, String) in names.enumerated() {
            try cloud.write(WAVFile.bytes(clicks: [], duration: Double(index + Self.bars)), to: name)
        }
        let file: FolderFile? = try await cloud.look().files.first { file in file.place.path == names[0] }
        let decision: SongChange = .init([.drums: try #require(file)], for: song)
        let (keeper, shelf): (FolderKeeper, SongShelf) = (cloud.keeper, cloud.shelf)
        var hadDrums: [Bool] = []

        await keeper.take(
            try await cloud.look {
                if hadDrums.isEmpty {
                    Task { await keeper.take(decision) }
                }
                hadDrums.append(shelf.hasDrumRecording(song))
            }
        )
        await keeper.finish()

        #expect(hadDrums == [false, false, true, true])
        #expect(keeper.unplaced.map(\.place.path) == ["Second.wav", "Third.wav"])
    }

    @Test("[SR-9930eb/AK-htqq] follows the drummer while it takes the same file as a match by its sound")
    func followsBeforeMatch() async throws {
        let song: LibrarySong.ID = try #require(cloud.songs.first?.id)
        let beats: Set<Int> = [0, 1, 2, 4, 5, 8, 9, 10, 11, 14, 17, 19, 20, 22]
        try cloud.writeStrokes(on: beats, to: "Notes.mid", "Take.wav")
        let (keeper, stage): (FolderKeeper, TestStage) = (cloud.keeper, cloud.stage)
        let look: FolderLook = try await cloud.look()
        let file: FolderFile = try #require(look.files.first { file in file.place.path == "Notes.mid" })
        // The app reads the files once to compare them and once more to take them.
        var copyCount: Int = 0
        await keeper.take(
            try await cloud.look {
                copyCount += 1
                stage.isPlaying = stage.isPlaying || copyCount == 3
            }
        )
        while !stage.isAwaited {
            try await Task.sleep(for: .milliseconds(1))
        }
        #expect(copyCount == 4)
        #expect(keeper.unplaced.contains(file))

        await keeper.take(SongChange([.score: file], for: song))
        stage.isPlaying = false
        await keeper.finish()

        #expect(try cloud.shelf.files(of: song).originalNames[.score] == "Notes.mid")
        #expect(cloud.songs.map(\.id) == [song])
        #expect(keeper.unplaced.map(\.place.path) == ["Take.wav"])
    }

    @Test("[SR-9930eb/AK-c6x3] keeps the loops and takes later versions by itself")
    func takesSuggestion() async throws {
        let song: LibrarySong.ID = try #require(cloud.songs.first?.id)
        try await cloud.practice(song)
        try cloud.writeScore("Songs.mid", bars: Self.newBars, keys: [])
        try await cloud.sync()

        await cloud.keeper.take(try #require(cloud.keeper.suggestions.first))
        await cloud.keeper.finish()

        #expect(try await cloud.barCount() == Self.newBars)
        #expect(try await cloud.isPracticed(song))
        #expect(cloud.keeper.unplaced.isEmpty)
        #expect(cloud.keeper.suggestions.isEmpty)
        #expect(cloud.keeper.waiting.map(\.reason) == [.surplus])
        #expect(cloud.keeper.choosable.map(\.place.path) == ["Album/Song.mid"])

        try cloud.writeScore("Songs.mid", bars: Self.newBars * 2, keys: [])
        try await cloud.sync()
        #expect(try await cloud.barCount() == Self.newBars * 2)
    }

    @Test("[SR-9930eb/AK-jm4z] [SR-9930eb/AK-rm9y] takes a file for the chosen part after the song")
    func takesChoice() async throws {
        let song: LibrarySong.ID = try #require(cloud.songs.first?.id)
        try cloud.writeSong("Bounce")
        try cloud.move("Bounce.mid", to: "Album/Else.mid")
        try await cloud.sync()
        let file: FolderFile = try #require(cloud.keeper.unplaced.last)

        cloud.stage.isPlaying = true
        await cloud.keeper.take(SongChange([.drums: file], for: song))
        #expect(cloud.keeper.unplaced.map(\.place.path) == ["Album/Else.mid"])
        #expect(!cloud.shelf.hasDrumRecording(song))

        cloud.stage.isPlaying = false
        await cloud.keeper.finish()

        #expect(cloud.shelf.hasDrumRecording(song))
        #expect(try await cloud.barCount() == Self.bars)
    }

    @Test("[SR-9930eb/AK-c4qh] follows a decision with the version that is there when the song stops")
    func takesNewestVersion() async throws {
        let song: LibrarySong.ID = try #require(cloud.songs.first?.id)
        try cloud.writeScore("Idea.mid", bars: Self.newBars, keys: [])
        try await cloud.sync()
        cloud.stage.isPlaying = true
        await cloud.keeper.take(SongChange([.score: try #require(cloud.keeper.unplaced.first)], for: song))
        #expect(cloud.keeper.unplaced.isEmpty)

        try cloud.writeScore("Idea.mid", bars: Self.newBars * 2, keys: [])
        await cloud.keeper.take(try await cloud.look())
        #expect(cloud.keeper.unplaced.isEmpty)
        #expect(cloud.keeper.suggestions.isEmpty)
        cloud.stage.isPlaying = false
        await cloud.keeper.finish()

        #expect(try await cloud.barCount() == Self.newBars * 2)
        #expect(cloud.stage.problems.isEmpty)
    }

    @Test("[SR-9930eb/AK-b8xf] follows a decision after the next start if the app ends before the song stops")
    func keepsDecision() async throws {
        let song: LibrarySong.ID = try #require(cloud.songs.first?.id)
        try cloud.writeScore("Idea.mid", bars: Self.newBars, keys: [])
        try await cloud.sync()
        cloud.stage.isPlaying = true
        await cloud.keeper.take(SongChange([.score: try #require(cloud.keeper.unplaced.first)], for: song))
        #expect(try await cloud.barCount() == Self.bars)

        let stage: TestStage = .init()
        let keeper: FolderKeeper = try cloud.restart(on: stage)
        await keeper.take(try await cloud.look())
        #expect(keeper.unplaced.isEmpty)
        await keeper.finish()

        #expect(try await cloud.barCount() == Self.newBars)
        #expect(cloud.songs.map(\.id) == [song])
        #expect(keeper.unplaced.isEmpty)
        #expect(stage.problems.isEmpty)
    }

    @Test("[SR-9930eb/AK-zg7m] forgets a decision about a file that is gone at the next start")
    func forgetsDecisionAboutLostFile() async throws {
        let song: LibrarySong.ID = try #require(cloud.songs.first?.id)
        try cloud.writeScore("Idea.mid", bars: Self.newBars, keys: [])
        try await cloud.sync()
        cloud.stage.isPlaying = true
        await cloud.keeper.take(SongChange([.score: try #require(cloud.keeper.unplaced.first)], for: song))
        try cloud.move("Idea.mid", to: "Album/Old idea.mid")

        let keeper: FolderKeeper = try cloud.restart(on: TestStage())
        await keeper.take(try await cloud.look())
        await keeper.finish()
        try cloud.writeScore("Idea.mid", bars: Self.newBars * 2, keys: [])
        for ending: String in ["mid", "wav"] {
            try cloud.move("Album/Song.\(ending)", to: "Album/Better.\(ending)")
        }
        await keeper.take(try await cloud.look())
        await keeper.finish()

        #expect(keeper.unplaced.map(\.place.path).sorted() == ["Album/Old idea.mid", "Idea.mid"])
        #expect(try await cloud.barCount() == Self.bars)
        #expect(cloud.songs.map(\.title) == ["Better"])
    }

    @Test("[SR-9930eb/AK-tj9g] says why it cannot use the file that the drummer chose")
    func reportsDamagedFile() async throws {
        let song: LibrarySong.ID = try #require(cloud.songs.first?.id)
        try cloud.write([0], to: "Idea.mid")
        try await cloud.sync()
        #expect(cloud.stage.problems.isEmpty)

        await cloud.keeper.take(SongChange([.score: try #require(cloud.keeper.unplaced.first)], for: song))
        await cloud.keeper.finish()

        #expect(cloud.stage.problems.map(\.title) == ["ShedLight could not add “Idea.mid”"])
        #expect(cloud.stage.problems.map(\.message) == ["The file is not a MIDI file."])
        #expect(cloud.keeper.waiting.map(\.reason) == [.refused])
        #expect(try await cloud.barCount() == Self.bars)
        try await cloud.sync()
        #expect(cloud.stage.problems.count == 1)
    }

    @Test("[SR-9930eb/AK-k0dh] makes neither a suggestion nor a new version for a song that is gone")
    func forgetsSongThatIsGone() async throws {
        let song: LibrarySong.ID = try #require(cloud.songs.first?.id)
        try cloud.writeScore("Songs.mid", bars: Self.newBars, keys: [])
        try await cloud.sync()
        let suggestion: SongChange = try #require(cloud.keeper.suggestions.first)
        cloud.stage.isPlaying = true
        await cloud.keeper.take(suggestion)

        try cloud.shelf.remove(song)
        await cloud.keeper.leaveOut(song)
        #expect(cloud.keeper.unplaced.map(\.place.path) == ["Songs.mid"])
        #expect(cloud.keeper.suggestions.isEmpty)
        cloud.stage.isPlaying = false
        await cloud.keeper.finish()

        #expect(cloud.songs.isEmpty)
        #expect(cloud.keeper.unplaced.map(\.place.path) == ["Songs.mid"])
    }

    @Test("[SR-9930eb/AK-vzqn] offers the file that the song had before the one that is gone")
    func returnsToOlderFile() async throws {
        try cloud.writeScore("Songs.mid", bars: Self.newBars, keys: [])
        try await cloud.sync()
        await cloud.keeper.take(try #require(cloud.keeper.suggestions.first))
        await cloud.keeper.finish()
        try cloud.move("Songs.mid", to: "../Songs.mid")

        try await cloud.sync()

        #expect(cloud.keeper.unplaced.map(\.place.path) == ["Album/Song.mid"])
        #expect(try await cloud.barCount() == Self.newBars)
        let suggestion: SongChange = try #require(cloud.keeper.suggestions.first)
        #expect(suggestion.question(in: cloud.shelf.library) == "Use as the MIDI file for “Song”?")
        await cloud.keeper.take(suggestion)
        await cloud.keeper.finish()
        #expect(try await cloud.barCount() == Self.bars)
    }
}
