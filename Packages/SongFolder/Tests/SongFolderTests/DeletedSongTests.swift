import Testing

import struct Foundation.UUID

@testable import SongFolder

/// Checks what happens to a song whose files stand where those of a deleted one stood.
@Suite("Files at the places of a deleted song")
struct DeletedSongTests {
    /// The endings of the names of the files of a song.
    private static let endings: [String] = [".mid", ".mp3"]

    /// The folder with two songs that are in the library, "Old" and "Moon".
    private var folder: TestFolder
    /// The song "Old", which the drummer deletes.
    private let old: UUID
    /// The song "Moon".
    private let moon: UUID

    /// Lets the library take the songs.
    init() throws {
        var songs: TestFolder = .init()
        try songs.write("Old.mid", "Old.mp3")
        songs.sync()
        let first: UUID = try #require(songs.library.keys.first)
        try songs.write("Moon.mid", "Moon.mp3")
        songs.sync()
        old = first
        moon = try #require(songs.library.keys.first { song in song != first })
        folder = songs
    }

    /// Gives the files of a song another name, or takes them out of the folder.
    private mutating func rename(_ name: String, to other: String?) throws {
        for ending: String in Self.endings {
            try folder.move(name + ending, to: other.map { other in other + ending })
        }
    }

    /// Checks that no song waits for the files that are called "Old" now, and finds the songs of their next version.
    private mutating func songsOfNextVersion() throws -> [UUID] {
        #expect(folder.follow().isEmpty)
        #expect(folder.sync() == 0)
        #expect(!folder.waiting.keys.contains("Old.mid"))
        #expect(!folder.waiting.keys.contains("Old.mp3"))
        try folder.write("Old.mid")
        return folder.plan.changes.compactMap(\.song)
    }

    @Test("[SR-24dfa5/AK-gyg1] keeps the files of a song that swapped names with a deleted one")
    mutating func keepsSwappedFiles() throws {
        try rename("Old", to: "Between")
        try rename("Moon", to: "Old")
        try rename("Between", to: "Moon")

        // A song plays, so the app has seen the new names, but not followed them.
        folder.deleteSongs(besides: [moon])
        folder.skip(old)

        #expect(try songsOfNextVersion() == [moon])
        #expect(folder.waiting == ["Moon.mid": .deleted, "Moon.mp3": .deleted])
    }

    @Test("[SR-24dfa5/AK-gyg1] follows files to the place of a deleted song", arguments: [true, false])
    mutating func followsFiles(isFolderKnown: Bool) throws {
        try rename("Old", to: nil)
        try rename("Moon", to: "Old")

        folder.deleteSongs(besides: [moon])
        if isFolderKnown {
            folder.skip(old)
        } else {
            folder.memory.skip(old)
        }

        #expect(try songsOfNextVersion() == [moon])
    }
}
