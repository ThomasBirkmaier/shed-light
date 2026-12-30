import Testing

import struct Foundation.UUID

@testable import SongFolder

/// Checks how the folder changes songs that the library has taken from it.
@Suite("Later changes in the folder")
struct FolderTests {
    /// The folder with one song that is in the library.
    private var folder: TestFolder

    /// Lets the library take the song.
    init() throws {
        folder = TestFolder()
        try folder.write("Album/Song.mid", "Album/Song.mp3")
        folder.sync()
    }

    @Test("[SR-fbbd81/AK-v2h1] takes the new content of each file", arguments: ["Song.mid", "Song.mp3"])
    func takesNewContent(name: String) throws {
        var folder: TestFolder = folder
        try folder.write("Album/\(name)")

        let changes: [SongChange] = folder.plan.changes
        #expect(changes.map(\.song) == Array(folder.library.keys))
        #expect(changes.flatMap(\.files.values).map(\.place.path) == ["Album/\(name)"])
        #expect(folder.sync() == 1)
        #expect(folder.sync() == 0)
        #expect(folder.songs == [["Album/Song.mid", "Album/Song.mp3", nil]])
    }

    @Test(
        "[SR-fbbd81/AK-frns] [SR-fbbd81/AK-f8pd] takes the first recording of the drums",
        arguments: ["Song Drums", "Drums"]
    )
    func takesDrums(name: String) throws {
        var folder: TestFolder = folder
        try folder.write("Album/\(name).mp3")

        #expect(folder.sync() == 1)
        #expect(folder.songs == [["Album/Song.mid", "Album/Song.mp3", "Album/\(name).mp3"]])
    }

    @Test("[SR-fbbd81/AK-jv0x] takes the newer one of two recordings, and the older one after it changed")
    func takesNewerRecording() throws {
        var folder: TestFolder = folder
        try folder.write("Album/Song.wav")
        folder.sync()
        #expect(folder.songs == [["Album/Song.mid", "Album/Song.wav", nil]])
        #expect(folder.waiting == ["Album/Song.mp3": .surplus])

        try folder.write("Album/Song.mp3")
        #expect(folder.sync() == 1)
        #expect(folder.songs == [["Album/Song.mid", "Album/Song.mp3", nil]])
        #expect(folder.sync() == 0)
    }

    @Test(
        "[SR-fbbd81/AK-pg1c] [SR-fbd483/AK-gg1n] prefers a recording whose name says that it lacks the drums")
    func prefersNamedRecording() throws {
        var new: TestFolder = .init()
        try new.write("Song.mid", "Song without drums.mp3", "Song Drums.mp3")
        new.sync()
        let songs: [[String?]] = new.songs

        try new.write("Song.mp3")
        #expect(new.sync() == 0)
        #expect(new.waiting == ["Song.mp3": .surplus])
        #expect(new.songs == songs)
    }

    @Test("[SR-fbbd81/AK-gf4c] takes a newer MIDI file also if the name of the old one has the word drums")
    func takesNewerScore() throws {
        var other: TestFolder = .init()
        try other.write("Song Drums.mid", "Song.mp3")
        other.sync()
        try other.write("Song.mid")

        #expect(other.sync() == 1)
        #expect(other.songs == [["Song.mid", "Song.mp3", nil]])
        #expect(other.waiting == ["Song Drums.mid": .surplus])
    }

    @Test("[SR-fbbd81/AK-jj1j] leaves a recording with another name although the old one is gone")
    func leavesRecordingOfNextSong() throws {
        var folder: TestFolder = folder
        try folder.move("Album/Song.mp3", to: nil)
        try folder.write("Album/Final mix.wav")

        #expect(folder.follow().isEmpty)
        #expect(folder.sync() == 0)
        #expect(folder.waiting == ["Album/Final mix.wav": .noScore])

        try folder.write("Album/Final mix.mid")
        #expect(folder.sync() == 1)
        #expect(folder.songs.count == 2)
    }

    @Test("[SR-fbbd81/AK-d0br] leaves a recording with another name as long as the old one is there")
    func leavesOtherRecording() throws {
        var folder: TestFolder = folder
        try folder.write("Album/Other.mp3")

        #expect(folder.sync() == 0)
        #expect(folder.waiting == ["Album/Other.mp3": .noScore])

        try folder.write("Album/Other.mid")
        #expect(folder.sync() == 1)
        #expect(folder.songs.last == ["Album/Song.mid", "Album/Song.mp3", nil])
    }

    @Test("[SR-fbbd81/AK-ftfy] takes other files for a second song if those of the first one are gone")
    func takesSecondSong() throws {
        var folder: TestFolder = folder
        try folder.move("Album/Song.mid", to: nil)
        try folder.move("Album/Song.mp3", to: nil)
        try folder.write("Album/Other.mid", "Album/Other.mp3")

        folder.sync()
        #expect(folder.songs.count == 2)
    }

    @Test("[SR-7a013c/AK-h24q] [SR-7a013c/AK-dykj] changes nothing when files are missing or come back")
    func keepsSongs() {
        let full: FolderPlan = folder.plan
        let empty: FolderPlan = .init(
            [],
            memory: folder.memory,
            songs: Set(folder.library.keys),
            decisions: [],
            matches: []
        )
        var memory: FolderMemory = folder.memory

        #expect(memory.follow([], for: Set(folder.library.keys)).isEmpty)
        #expect(memory == folder.memory)
        for plan: FolderPlan in [empty, full] {
            #expect(plan.changes.isEmpty)
            #expect(plan.missing.isEmpty)
        }
    }

    @Test("[SR-7a013c/AK-nwjj] keeps the recording that counts while the list of files lacks it")
    func keepsMissingRecording() throws {
        var other: TestFolder = .init()
        try other.write("Song.mid", "Song.mp3", "Song.wav")
        other.sync()
        var full: TestFolder = other

        try other.move("Song.wav", to: nil)
        #expect(other.sync() == 0)
        #expect(other.waiting == ["Song.mp3": .older])

        full.memory = other.memory
        #expect(full.sync() == 0)
    }

    @Test("[SR-7a013c/AK-jhrb] keeps the recording without drums while the list lacks it")
    func keepsMissingNamedRecording() throws {
        var other: TestFolder = .init()
        try other.write("Song.mid", "Song wo Drums.mp3", "Song.mp3")
        other.sync()
        #expect(other.sync() == 0)
        let full: TestFolder = other

        try other.move("Song wo Drums.mp3", to: nil)
        #expect(other.sync() == 0)
        #expect(other.waiting == ["Song.mp3": .older])

        // The full list plans nothing either.
        var again: TestFolder = full
        again.memory = other.memory
        #expect(again.sync() == 0)
        #expect(again.waiting == ["Song.mp3": .surplus])

        // A new export of the other recording counts, because the drummer has made it since.
        try other.write("Song.mp3")
        #expect(other.sync() == 1)
        #expect(other.songs == [["Song.mid", "Song.mp3", nil]])
    }

    @Test("[SR-fbbd81/AK-p9tq] returns to the named recording that was missing for a while")
    func returnsToNamedRecording() throws {
        var other: TestFolder = .init()
        try other.write("Song.mid", "Song without drums.mp3")
        other.sync()
        try other.copy("Song without drums.mp3", to: "Elsewhere/Backup.mp3")
        try other.move("Song without drums.mp3", to: nil)
        try other.write("Song.mp3")
        other.sync()
        #expect(other.songs == [["Song.mid", "Song.mp3", nil]])

        try other.copy("Elsewhere/Backup.mp3", to: "Song without drums.mp3")

        #expect(other.sync() == 1)
        #expect(other.songs == [["Song.mid", "Song without drums.mp3", nil]])
        #expect(other.sync() == 0)
    }

    @Test("[SR-fbd483/AK-nhrq] waits for a newer version that the iPhone does not know yet")
    func waitsForUnknownVersion() throws {
        var other: TestFolder = .init()
        try other.write("Song.mid", "Song.mp3", "Song.wav")
        other.sync()
        try other.lose("Song.wav")

        #expect(other.plan.changes.isEmpty)
        #expect(other.plan.missing.map(\.path) == ["Song.wav"])
        #expect(other.waiting == ["Song.mp3": .surplus, "Song.wav": .loading])
    }

    @Test("[SR-05a410/AK-s98f] [SR-fbd483/AK-hxzx] leaves a deleted song out and says so")
    func leavesDeletedSong() {
        var folder: TestFolder = folder
        folder.deleteSongs(besides: [])

        #expect(folder.sync() == 0)
        #expect(folder.plan.missing.isEmpty)
        #expect(folder.waiting == ["Album/Song.mid": .deleted, "Album/Song.mp3": .deleted])
    }

    @Test("[SR-05a410/AK-ygbm] leaves a song out that the drummer deleted while a new version was on its way")
    func leavesSongWithLateVersion() throws {
        var folder: TestFolder = folder
        let song: UUID = try #require(folder.library.keys.first)
        try folder.announce("Album/Song.mid")
        folder.deleteSongs(besides: [])
        folder.skip(song)
        try folder.fetch("Album/Song.mid")

        #expect(folder.sync() == 0)
    }

    @Test("[SR-05a410/AK-qwk6] leaves a song out that the drummer deleted before the app saw the folder")
    func leavesSongWithoutLook() throws {
        var folder: TestFolder = folder
        let song: UUID = try #require(folder.library.keys.first)
        let other: TestFolder = folder
        try folder.write("Album/Song.mid")
        folder.deleteSongs(besides: [])
        folder.memory.skip(song)

        // The first list of the files can be incomplete.
        #expect(folder.memory.follow([], for: []).isEmpty)
        _ = folder.follow()
        #expect(folder.sync() == 0)
        #expect(folder.waiting == ["Album/Song.mid": .deleted, "Album/Song.mp3": .deleted])

        // Files that are gone by then never stand for new ones whose version is still on its way.
        var empty: TestFolder = other
        empty.deleteSongs(besides: [])
        empty.memory.skip(song)
        for name: String in ["Song.mid", "Song.mp3"] {
            try empty.move("Album/\(name)", to: nil)
        }
        try empty.lose("Album/Next.mid")
        #expect(empty.follow().isEmpty)
        try empty.write("Album/Next.mid", "Album/Next.mp3")
        #expect(empty.follow().isEmpty)
        #expect(empty.sync() == 1)

        try folder.write("Album/Song.mid")
        #expect(folder.sync() == 1)
    }

    @Test("[SR-05a410/AK-q9mh] takes all files of a deleted song after one has changed")
    func takesChangedDeletedSong() throws {
        var folder: TestFolder = folder
        folder.deleteSongs(besides: [])
        try folder.write("Album/Song.mid")

        #expect(folder.sync() == 1)
        #expect(folder.songs == [["Album/Song.mid", "Album/Song.mp3", nil]])
    }

    @Test("[SR-05a410/AK-v9hz] names the deletion for a needless recording of a song that came back before")
    func leavesNeedlessRecordingAgain() throws {
        var folder: TestFolder = folder
        for paths: [String] in [[], ["Album/Song wo Drums.mp3", "Album/Song.mp3"]] {
            for path: String in paths {
                try folder.write(path)
            }
            folder.sync()
            #expect(folder.library.count == 1)
            let song: UUID = try #require(folder.library.keys.first)
            folder.deleteSongs(besides: [])
            folder.skip(song)
        }

        #expect(folder.sync() == 0)
        #expect(Set(folder.waiting.values) == [.deleted])
        #expect(folder.plan.unplaced.isEmpty)
    }

    @Test("[SR-05a410/AK-b2s4] takes a deleted song again if the drummer asks for it")
    func takesDeletedSong() throws {
        var folder: TestFolder = folder
        let known: Set<UUID> = .init(folder.library.keys)
        try folder.write("Other/Song.mid", "Other/Song.mp3")
        folder.sync()
        folder.deleteSongs(besides: known)

        folder.memory.forgetFiles(besidesThoseOf: known)

        #expect(folder.plan.changes.map(\.album) == ["Other"])
        #expect(folder.plan.changes.map(\.song) == [nil])
    }
}
