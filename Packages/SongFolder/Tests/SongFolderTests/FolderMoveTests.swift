import Testing

import struct Foundation.Data
import class Foundation.JSONDecoder
import class Foundation.JSONEncoder
import struct Foundation.UUID

@testable import SongFolder

/// Checks how the app follows files that the drummer renames or moves, and what it remembers.
@Suite("Files at new places")
struct FolderMoveTests {
    /// The folder with one song that is in the library.
    private var folder: TestFolder

    /// Lets the library take the song.
    init() throws {
        folder = TestFolder()
        try folder.write("Album/Song.mid", "Album/Song.mp3")
        folder.sync()
    }

    @Test("[SR-24dfa5/AK-h4nn] brings the song to the album whose folder has its files now")
    func followsFolder() throws {
        var folder: TestFolder = folder
        let song: UUID = try #require(folder.library.keys.first)
        for name: String in ["Song.mid", "Song.mp3"] {
            try folder.move("Album/\(name)", to: "Better/\(name)")
        }

        #expect(folder.follow() == [SongMove(song: song, oldAlbums: ["Album"], newAlbum: "Better")])
        #expect(folder.follow().isEmpty)
        #expect(folder.sync() == 0)

        try folder.write("Better/Song.mid")
        #expect(folder.plan.changes.map(\.song) == [song])
    }

    @Test("[SR-24dfa5/AK-h4nn] waits with the album until all files of the song are at their new place")
    func waitsForWholeMove() throws {
        var folder: TestFolder = folder
        try folder.move("Album/Song.mid", to: "Song.mid")
        #expect(folder.follow().isEmpty)
        #expect(folder.sync() == 0)

        try folder.move("Album/Song.mp3", to: "Song.mp3")
        let moves: [SongMove] = folder.follow()
        #expect(moves.map(\.oldAlbums) == [["Album", nil]])
        #expect(moves.map(\.newAlbum) == [nil])
    }

    @Test("[SR-24dfa5/AK-yghd] knows a file under its new name")
    func followsName() throws {
        var folder: TestFolder = folder
        let song: UUID = try #require(folder.library.keys.first)
        try folder.move("Album/Song.mid", to: "Album/Drums final.mid")

        #expect(folder.follow().isEmpty)
        #expect(folder.sync() == 0)

        try folder.write("Album/Drums final.mid")
        #expect(folder.plan.changes.map(\.song) == [song])
        #expect(folder.plan.changes.map { change in Array(change.files.keys) } == [[.score]])
    }

    @Test("[SR-24dfa5/AK-qxf6] does not guess which of two equal files is the old one")
    func doesNotGuess() throws {
        var folder: TestFolder = folder
        try folder.move("Album/Song.mp3", to: "Album/Copy.mp3")
        try folder.copy("Album/Copy.mp3", to: "Album/Second copy.mp3")
        let before: FolderMemory = folder.memory

        #expect(folder.follow().isEmpty)
        #expect(folder.memory == before)
    }

    @Test("reads back what it stored")
    func storesMemory() throws {
        let data: Data = try JSONEncoder().encode(folder.memory)
        #expect(try JSONDecoder().decode(FolderMemory.self, from: data) == folder.memory)
    }

    @Test(
        "refuses a stored memory that it cannot use",
        arguments: [
            #"{"version":2,"files":[]}"#, #"{"files":[]}"#,
            #"{"version":1,"files":[{"path":"","entry":{"version":{"size":1,"second":1},"isRefused":false}}]}"#
        ]
    )
    func refusesMemory(text: String) {
        #expect(throws: (any Error).self) {
            try JSONDecoder().decode(FolderMemory.self, from: Data(text.utf8))
        }
    }
}
