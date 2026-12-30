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

    /// Returns the move of a song between two folders.
    private func move(of song: UUID, from old: String, to new: String) throws -> SongMove {
        let places: [FilePlace] = [old, new].compactMap { path in FilePlace(path: "\(path)/Song.mid") }
        return try #require(SongMove(of: song, from: [places[0]], to: [places[1]]))
    }

    @Test("[SR-24dfa5/AK-h4nn] brings the song to the album whose folder has its files now")
    func followsFolder() throws {
        var folder: TestFolder = folder
        let song: UUID = try #require(folder.library.keys.first)
        for name: String in ["Song.mid", "Song.mp3"] {
            try folder.move("Album/\(name)", to: "Better/\(name)")
        }

        #expect(folder.follow() == [try move(of: song, from: "Album", to: "Better")])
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

    @Test("[SR-99dc5e/AK-qrk2] tells about a song in another inner folder of its album")
    func followsInnerFolder() throws {
        var folder: TestFolder = folder
        let song: UUID = try #require(folder.library.keys.first)
        try folder.move("Album/Song.mid", to: "Album/Inner/Song.mid")
        #expect(folder.follow().isEmpty)
        try folder.move("Album/Song.mp3", to: "Album/Inner/Song.mp3")

        #expect(folder.follow() == [try move(of: song, from: "Album", to: "Album/Inner")])
        #expect(folder.follow().isEmpty)
        #expect(folder.sync() == 0)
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

    @Test("[SR-24dfa5/AK-dfb6] keeps the files of each song when names go on from one song to the next")
    func followsShiftedNames() throws {
        var album: TestFolder = .init()
        // The recordings of one export have the same length and the same time.
        let endings: [String] = [".mid", " wo Drums.wav", " Drums.wav"]
        try album.write("Album/Take 1.mid", "Album/Take 1 wo Drums.wav")
        try album.copy("Album/Take 1 wo Drums.wav", to: "Album/Take 1 Drums.wav")
        album.sync()
        let first: UUID = try #require(album.library.keys.first)
        try album.write("Album/Take 2.mid", "Album/Take 2 wo Drums.wav")
        try album.copy("Album/Take 2 wo Drums.wav", to: "Album/Take 2 Drums.wav")
        album.sync()
        let second: UUID = try #require(album.library.keys.first { song in song != first })
        #expect(album.library.count == 2)

        for ending: String in endings {
            try album.move("Album/Take 2\(ending)", to: "Album/Take 3\(ending)")
            try album.move("Album/Take 1\(ending)", to: "Album/Take 2\(ending)")
        }

        #expect(album.follow().isEmpty)
        #expect(album.sync() == 0)
        #expect(album.waiting.isEmpty)
        try album.write("Album/Take 2.mid")
        #expect(album.plan.changes.map(\.song) == [first])
        try album.write("Album/Take 2.mid", "Album/Take 3.mid")
        #expect(Set(album.plan.changes.map(\.song)) == [first, second])
    }

    @Test("[SR-24dfa5/AK-dfb6] keeps the files of two songs that swap their folders")
    func followsSwappedFolders() throws {
        var folder: TestFolder = folder
        try folder.write("Other/Song.mid", "Other/Song.mp3")
        folder.sync()
        for name: String in ["Song.mid", "Song.mp3"] {
            try folder.move("Album/\(name)", to: "Between/\(name)")
            try folder.move("Other/\(name)", to: "Album/\(name)")
            try folder.move("Between/\(name)", to: "Other/\(name)")
        }

        #expect(Set(folder.follow().map(\.newAlbum)) == ["Album", "Other"])
        #expect(folder.sync() == 0)
        #expect(folder.follow().isEmpty)
    }

    @Test("[SR-24dfa5/AK-t4rc] takes the files with the right names after the drummer swapped them")
    func takesCorrectedNames() throws {
        var album: TestFolder = .init()
        for title: String in ["One", "Two"] {
            try album.write("\(title).mid", "\(title) wo Drums.mp3", "\(title) Drums.mp3")
        }
        album.sync()
        let songs: [[String?]] = album.songs
        let pairs: [(String, String)] = [
            ("One Drums.mp3", "One wo Drums.mp3"), ("One.mid", "Two.mid")
        ]
        for (first, second): (String, String) in pairs {
            try album.move(first, to: "Between")
            try album.move(second, to: first)
            try album.move("Between", to: second)

            #expect(album.follow().isEmpty)
            #expect(Set(album.plan.changes.flatMap(\.files.values).map(\.place.path)) == [first, second])
            album.sync()
            #expect(album.songs == songs)
            #expect(album.sync() == 0)
        }
    }

    @Test("[SR-fbbd81/AK-v2h1] takes the new export for the song whose old files the drummer keeps aside")
    func takesExportBesideOldFiles() throws {
        var folder: TestFolder = folder
        let song: UUID = try #require(folder.library.keys.first)
        for ending: String in ["mid", "mp3"] {
            try folder.move("Album/Song.\(ending)", to: "Album/Old.\(ending)")
            try folder.write("Album/Song.\(ending)")
        }

        #expect(folder.follow().isEmpty)

        let change: SongChange = try #require(folder.plan.changes.first { change in change.song == song })
        #expect(Set(change.files.values.map(\.place.path)) == ["Album/Song.mid", "Album/Song.mp3"])
    }

    @Test("[SR-24dfa5/AK-fjq0] follows the files of a song to the place of one that is deleted")
    func followsToPlaceOfDeletedSong() throws {
        var folder: TestFolder = folder
        let deleted: UUID = try #require(folder.library.keys.first)
        folder.deleteSongs(besides: [])
        folder.skip(deleted)
        for name: String in ["Song.mid", "Song.mp3"] {
            try folder.move("Album/\(name)", to: nil)
            try folder.write("Other/\(name)")
        }
        #expect(folder.sync() == 1)
        let song: UUID = try #require(folder.library.keys.first)

        for name: String in ["Song.mid", "Song.mp3"] {
            try folder.move("Other/\(name)", to: "Album/\(name)")
        }

        #expect(folder.follow() == [try move(of: song, from: "Other", to: "Album")])
        #expect(folder.sync() == 0)
    }

    @Test("[SR-24dfa5/AK-q88r] tells the recordings of one export apart when all files get another name")
    func followsNamesOfOneExport() throws {
        var album: TestFolder = .init()
        try album.write("Song.mid", "Song wo Drums.wav")
        try album.copy("Song wo Drums.wav", to: "Song Drums.wav")
        album.sync()
        let song: UUID = try #require(album.library.keys.first)

        for ending: String in [".mid", " wo Drums.wav", " Drums.wav"] {
            try album.move("Song\(ending)", to: "Moon\(ending)")
        }

        #expect(album.follow().isEmpty)
        #expect(album.sync() == 0)
        #expect(album.waiting.isEmpty)
        #expect(
            album.filesWithOtherNames(of: song, than: FileNames([:])) == [
                .band: "Moon wo Drums.wav", .drums: "Moon Drums.wav", .score: "Moon.mid"
            ]
        )
    }

    @Test("[SR-24dfa5/AK-yghd] follows a recording to a name with its part beside a copy in another folder")
    func followsNameBesideBackup() throws {
        var album: TestFolder = .init()
        try album.write("Live/Song.mid", "Live/Song.mp3")
        album.sync()
        let song: UUID = try #require(album.library.keys.first)
        for name: String in ["Song.mid", "Song.mp3"] {
            try album.copy("Live/\(name)", to: "Backup/\(name)")
        }
        album.sync()

        try album.move("Live/Song.mid", to: nil)
        try album.write("Live/Moon.mid")
        try album.move("Live/Song.mp3", to: "Live/Moon wo Drums.mp3")

        #expect(album.follow().isEmpty)
        #expect(album.plan.changes.map(\.song) == [song])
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

    @Test("[SR-223073/AK-txr0] reads back what it stored")
    mutating func storesMemory() throws {
        let file: FolderFile = .init(
            place: try #require(FilePlace(path: "Album/Übung 1.wav")),
            kind: .audio,
            version: .unknown,
            isHere: false
        )
        folder.memory.decisions = [SongChange([.band: file], for: UUID()).chosen(at: 1)]
        let data: Data = try JSONEncoder().encode(folder.memory)
        #expect(try JSONDecoder().decode(FolderMemory.self, from: data) == folder.memory)
    }

    @Test(
        "[SR-34f17a/AK-z0f4] refuses a stored memory that it cannot use",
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
