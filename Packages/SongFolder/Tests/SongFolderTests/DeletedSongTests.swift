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

    @Test("[SR-24dfa5/AK-czn1] gives a song its files back when the one that took them is deleted")
    mutating func givesFilesBack() throws {
        try rename("Old", to: nil)
        try rename("Moon", to: "Old")
        // The files count for the song that had these names before.
        #expect(folder.follow().isEmpty)
        #expect(folder.plan.changes.map(\.song) == [old])
        folder.sync()

        folder.deleteSongs(besides: [moon])
        folder.skip(old)

        #expect(try songsOfNextVersion() == [moon])
    }

    @Test("[SR-24dfa5/AK-czn1] gives a song its files back while the app reads them for the deleted one")
    mutating func givesFilesBackWhileReading() throws {
        try rename("Old", to: nil)
        try rename("Moon", to: "Old")
        #expect(folder.follow().isEmpty)
        let change: SongChange = try #require(folder.plan.changes.first)
        #expect(change.song == old)

        folder.deleteSongs(besides: [moon])
        folder.skip(old)
        folder.skip(change, of: old)

        #expect(try songsOfNextVersion() == [moon])
    }

    @Test("[SR-24dfa5/AK-krfd] does not give the files of a deleted song to one that has only some of them")
    mutating func keepsSharedScore() throws {
        try folder.copy("Old.mid", to: "Luna.mid")
        try folder.write("Luna.mp3")
        folder.sync()
        let luna: UUID = try #require(folder.library.keys.first { song in song != old && song != moon })
        try rename("Luna", to: nil)
        #expect(folder.follow().isEmpty)

        folder.deleteSongs(besides: [luna, moon])
        folder.skip(old)

        #expect(folder.follow().isEmpty)
        #expect(folder.sync() == 0)
        #expect(folder.waiting == ["Old.mid": .deleted, "Old.mp3": .deleted])
        try folder.write("Old.mp3", "Old.mid")
        #expect(folder.plan.changes.map(\.song).allSatisfy { song in song != luna })
    }

    @Test("[SR-24dfa5/AK-krfd] follows a copy of a deleted song to its new name")
    mutating func followsCopy() throws {
        for ending: String in Self.endings {
            try folder.copy("Old\(ending)", to: "B/Old\(ending)")
        }
        folder.sync()
        let copy: UUID = try #require(folder.library.keys.first { song in song != old && song != moon })
        try rename("B/Old", to: "B/Luna")

        folder.deleteSongs(besides: [copy, moon])
        folder.skip(old)

        #expect(folder.follow().isEmpty)
        #expect(folder.sync() == 0)
        try folder.write("B/Luna.mid", "B/Luna.mp3")
        #expect(folder.plan.changes.map(\.song) == [copy])
    }

    @Test("[SR-24dfa5/AK-sp15] does not mix up two recordings at the places of a deleted song")
    func keepsParts() throws {
        var album: TestFolder = .init()
        try album.write("Old.mid", "Old wo Drums.mp3", "Old Drums.mp3")
        album.sync()
        let first: UUID = try #require(album.library.keys.first)
        try album.write("Moon.mid", "Moon.mp3")
        try album.copy("Moon.mp3", to: "Moon Drums.mp3")
        album.sync()

        for ending: String in [".mid", " wo Drums.mp3", " Drums.mp3"] {
            try album.move("Old\(ending)", to: nil)
        }
        for ending: String in [".mid", ".mp3", " Drums.mp3"] {
            try album.move("Moon\(ending)", to: "Old\(ending)")
        }
        #expect(album.follow().isEmpty)
        album.sync()
        album.deleteSongs(besides: Set(album.library.keys).subtracting([first]))
        album.skip(first)

        try album.write("Old.mp3")
        #expect(album.plan.changes.map { change in Array(change.files.keys) } == [[.band]])
    }

    @Test("[SR-05a410/AK-s98f] leaves a deleted song out beside a copy of its files that another song has")
    mutating func leavesCopy() throws {
        for ending: String in Self.endings {
            try folder.copy("Old\(ending)", to: "Copy\(ending)")
        }
        folder.sync()

        folder.deleteSongs(besides: Set(folder.library.keys).subtracting([old]))
        folder.skip(old)

        #expect(folder.follow().isEmpty)
        #expect(folder.sync() == 0)
        #expect(folder.waiting == ["Old.mid": .deleted, "Old.mp3": .deleted])
    }

    @Test(
        "[SR-05a410/AK-ykks] leaves a deleted song out when its files get other places",
        arguments: ["Other/Old", "Star"]
    )
    mutating func leavesMovedSong(place: String) throws {
        folder.deleteSongs(besides: [moon])
        for ending: String in Self.endings {
            try folder.move("Old\(ending)", to: place + ending)
        }
        _ = folder.follow()

        #expect(folder.sync() == 0)
        #expect(folder.waiting == ["\(place).mid": .deleted, "\(place).mp3": .deleted])
    }
}
