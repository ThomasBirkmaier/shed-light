import Testing

import struct Foundation.Data
import class Foundation.JSONDecoder
import class Foundation.JSONEncoder
import struct Foundation.UUID

@testable import SongFolder

/// Checks what becomes of a file for which the drummer has chosen the song.
@Suite("Decisions of the drummer")
struct DecisionTests {
    /// A folder with a song in the library and a file with another name.
    private var folder: TestFolder
    /// The song.
    private let song: UUID

    /// Prepares the folder.
    init() throws {
        folder = TestFolder()
        try folder.write("Song.mid", "Song.mp3")
        folder.sync()
        song = try #require(folder.library.keys.first)
    }

    /// Lets the drummer choose the song and a part for a file.
    private mutating func decide(_ path: String, as part: SongPart) throws {
        let file: FolderFile = try #require(folder.plan.unplaced.first { file in file.place.path == path })
        folder.decide(SongChange([part: file], for: song))
    }

    @Test("[SR-9930eb/AK-c6x3] [SR-9930eb/AK-jm4z] keeps the song and the part of a file")
    mutating func keepsPart() throws {
        try folder.write("Bounce.mp3")
        try decide("Bounce.mp3", as: .drums)
        #expect(folder.sync() == 1)
        #expect(folder.songs == [["Song.mid", "Song.mp3", "Bounce.mp3"]])
        #expect(folder.decisions.isEmpty)

        try folder.write("Bounce.mp3")

        #expect(folder.plan.changes.map(\.song) == [song])
        #expect(folder.plan.changes.map { change in Array(change.files.keys) } == [[.drums]])
    }

    @Test("[SR-9930eb/AK-nwb0] keeps the part that the drummer chose although the name says another one")
    mutating func keepsPartAgainstName() throws {
        try folder.write("Idea Drums.mp3")
        try decide("Idea Drums.mp3", as: .band)
        folder.sync()
        try folder.write("Idea Drums.mp3")

        #expect(folder.plan.changes.map { change in Array(change.files.keys) } == [[.band]])
    }

    @Test("[SR-9930eb/AK-nwb0] keeps the chosen file, also if an older one has the name of the song")
    mutating func keepsChosenFile() throws {
        try folder.write("Idea.mp3", "Song.mp3")
        try decide("Idea.mp3", as: .band)

        #expect(folder.sync() == 1)
        #expect(folder.sync() == 0)
        #expect(folder.songs == [["Song.mid", "Idea.mp3", nil]])
        #expect(folder.waiting == ["Song.mp3": .surplus])

        try folder.move("Song.mp3", to: nil)
        folder.sync()
        try folder.write("Song.mp3")
        #expect(folder.sync() == 0)
        #expect(folder.songs == [["Song.mid", "Idea.mp3", nil]])
        #expect(folder.waiting == ["Song.mp3": .surplus])
    }

    @Test("[SR-9930eb/AK-nwb0] keeps the chosen file after the next start of the app")
    mutating func remembersChoice() throws {
        try folder.write("Idea.mp3", "Song.mp3")
        try decide("Idea.mp3", as: .band)
        folder.sync()

        folder.memory = try JSONDecoder().decode(FolderMemory.self, from: JSONEncoder().encode(folder.memory))

        #expect(folder.sync() == 0)
        #expect(folder.songs == [["Song.mid", "Idea.mp3", nil]])
    }

    @Test("[SR-9930eb/AK-nwb0] reads the memory of the first version, which knows no choices")
    func readsOldMemory() throws {
        let stored: String = """
            {"version": 1, "files": [{"path": "Song.mp3", "entry": {
                "version": {"size": 1, "second": 2}, "part": "band", "song": "\(song.uuidString)",
                "isRefused": false, "isReplaced": false
            }}]}
            """

        let memory: FolderMemory = try JSONDecoder().decode(FolderMemory.self, from: Data(stored.utf8))

        #expect(memory.decisions.isEmpty)
        #expect(!memory.knowsMapSources)
        #expect(memory.songs(below: []) == [song])
        #expect(memory.files(of: song).values.map(\.choice) == [nil])
    }

    @Test("[SR-9930eb/AK-c4qh] follows a decision as soon as the file is on the iPhone")
    mutating func waitsForFile() throws {
        try folder.announce("Bounce.mp3")
        #expect(folder.plan.missing.map(\.path) == ["Bounce.mp3"])
        try decide("Bounce.mp3", as: .drums)
        #expect(folder.plan.unplaced.isEmpty)
        #expect(folder.sync() == 0)
        #expect(folder.waiting == ["Bounce.mp3": .loading])

        // The export goes on under the same name.
        try folder.write("Bounce.mp3")

        #expect(folder.sync() == 1)
        #expect(folder.songs == [["Song.mid", "Song.mp3", "Bounce.mp3"]])
    }

    @Test("[SR-9930eb/AK-c4qh] keeps a decision while the list lacks the file")
    mutating func survivesIncompleteList() throws {
        try folder.write("Bounce.mp3")
        try decide("Bounce.mp3", as: .drums)
        try folder.move("Bounce.mp3", to: nil)
        #expect(folder.sync() == 0)

        try folder.write("Bounce.mp3")

        #expect(folder.sync() == 1)
    }

    @Test("[SR-9930eb/AK-jm4z] makes a new song of the chosen files")
    mutating func makesNewSong() throws {
        try folder.write("Idea.mp3", "Other.mid")
        let files: [FolderFile] = folder.plan.unplaced
        folder.decide(SongChange([.drums: files[0], .score: files[1]], for: nil))

        #expect(folder.sync() == 1)
        #expect(folder.decisions.isEmpty)
        #expect(folder.songs == [["Other.mid", nil, "Idea.mp3"], ["Song.mid", "Song.mp3", nil]])
        #expect(folder.sync() == 0)
    }

    @Test("[SR-9930eb/AK-k0dh] forgets a decision for a song that is gone or for a file that nobody can read")
    mutating func forgetsVainDecision() throws {
        try folder.write("Bounce.mp3")
        try decide("Bounce.mp3", as: .drums)
        let change: SongChange = try #require(folder.plan.changes.first)
        #expect(Array(change.choices.keys) == [.drums])

        var damaged: TestFolder = folder
        damaged.memory.refuse(change, for: .drums)
        #expect(damaged.plan.decisions.isEmpty)
        #expect(damaged.waiting == ["Bounce.mp3": .refused])

        folder.skip(change, of: song)
        folder.deleteSongs(besides: [])
        #expect(folder.plan.decisions.isEmpty)
        #expect(folder.plan.unplaced.map(\.place.path) == ["Bounce.mp3"])
    }

    @Test("[SR-9930eb/AK-vzqn] lets the drummer return to the file that the song had before")
    mutating func returnsToOlderFile() throws {
        try folder.write("Song v2.mp3")
        try decide("Song v2.mp3", as: .band)
        folder.sync()
        try folder.move("Song v2.mp3", to: nil)

        #expect(folder.sync() == 0)
        #expect(folder.waiting == ["Song.mp3": .older])
        #expect(folder.plan.unplaced.map(\.place.path) == ["Song.mp3"])
        #expect(folder.plan.puzzles.isEmpty)

        try decide("Song.mp3", as: .band)
        #expect(folder.sync() == 1)
        #expect(folder.songs == [["Song.mid", "Song.mp3", nil]])
        #expect(folder.waiting.isEmpty)
        #expect(folder.sync() == 0)
    }
}
