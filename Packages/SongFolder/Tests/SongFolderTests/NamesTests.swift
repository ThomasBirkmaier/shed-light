import Testing

@testable import SongFolder

/// Checks what the app makes of files whose names say another song or another part than before.
@Suite("Names that change or mislead")
struct NamesTests {
    @Test(
        "[SR-fbbd81/AK-shvw] takes a new recording beside the old one that the drummer has renamed",
        arguments: [("Song Drums.mp3", ["Song Drums.mp3"]), ("Song with drums.mp3", [])]
    )
    func takesRecordingBesideRenamedOne(name: String, drums: [String]) throws {
        var folder: TestFolder = .init()
        try folder.write("Song.mid", "Song.mp3")
        folder.sync()
        try folder.move("Song.mp3", to: name)
        _ = folder.follow()
        #expect(folder.sync() == 0)

        try folder.write("Song.mp3")
        while folder.sync() > 0 {
            // The renamed file gets its part after the new one has taken the old place.
        }

        #expect(folder.songs == [["Song.mid", "Song.mp3", drums.first]])
    }

    @Test("[SR-fbbd81/AK-shvw] takes a renamed recording for the part that its name says once it changes")
    func followsNewName() throws {
        var folder: TestFolder = .init()
        try folder.write("Song.mid", "Song.mp3")
        folder.sync()
        try folder.move("Song.mp3", to: "Song Drums.mp3")
        _ = folder.follow()

        try folder.write("Song Drums.mp3")
        folder.sync()

        #expect(folder.songs == [["Song.mid", "Song.mp3", "Song Drums.mp3"]])
    }

    @Test("[SR-fbbd81/AK-jv0x] takes a recording with the name of the MIDI file for the song, in any format")
    func takesEqualName() throws {
        var folder: TestFolder = .init()
        try folder.write("Drums.mid", "Drums.mp3")
        folder.sync()
        try folder.write("Drums.mp3", "Drums.wav")
        folder.sync()

        #expect(folder.songs == [["Drums.mid", "Drums.wav", nil]])
    }

    @Test("[SR-fbbd81/AK-m7n2] gives a MIDI file back that a song has replaced")
    func freesStray() throws {
        var folder: TestFolder = .init()
        try folder.write("Two.mid", "Two.mp3")
        folder.sync()
        try folder.move("Two.mid", to: "Idea.mid")
        _ = folder.follow()
        try folder.write("Two.mid")
        folder.sync()
        #expect(folder.songs == [["Two.mid", "Two.mp3", nil]])
        #expect(folder.waiting == ["Idea.mid": .surplus])

        try folder.write("Idea.mp3")
        folder.sync()

        #expect(folder.songs == [["Idea.mid", "Idea.mp3", nil], ["Two.mid", "Two.mp3", nil]])
        #expect(folder.waiting.isEmpty)
    }

    @Test("[SR-fbbd81/AK-swf3] does not take the first file of the next song for the last one")
    func leavesFirstFileOfNextSong() throws {
        var folder: TestFolder = .init()
        try folder.write("Two.mid", "Two.mp3")
        folder.sync()
        try folder.move("Two.mid", to: "Idea.mid")
        _ = folder.follow()
        try folder.write("Two.mid")
        folder.sync()
        #expect(folder.sync() == 0)

        try folder.write("Idea.mid")
        #expect(folder.sync() == 0)
        #expect(folder.songs == [["Two.mid", "Two.mp3", nil]])
        #expect(folder.waiting == ["Idea.mid": .noRecording])

        try folder.write("Idea.mp3")
        folder.sync()

        #expect(folder.songs == [["Idea.mid", "Idea.mp3", nil], ["Two.mid", "Two.mp3", nil]])
        #expect(folder.sync() == 0)
    }

    @Test("[SR-fbbd81/AK-kyxw] takes new drums that a song left if their name says only the part")
    func takesNamelessDrumsAgain() throws {
        var folder: TestFolder = .init()
        try folder.write("Song.mid", "Song.mp3", "Drums.mp3")
        folder.sync()
        try folder.write("Song Drums.mp3")
        folder.sync()
        #expect(folder.waiting == ["Drums.mp3": .surplus])

        try folder.write("Drums.mp3")

        #expect(folder.sync() == 1)
        #expect(folder.songs == [["Song.mid", "Song.mp3", "Drums.mp3"]])
    }

    @Test("[SR-fbbd81/AK-k9t9] gives a recording that a song has left to the song with its name")
    func freesDrums() throws {
        var folder: TestFolder = .init()
        try folder.write("Moon.mid", "Moon.mp3", "Song.mid", "Song.mp3", "Song Drums.mp3")
        folder.sync()
        try folder.move("Song Drums.mp3", to: "Moon Drums.mp3")
        _ = folder.follow()
        try folder.write("Song Drums.mp3")
        folder.sync()

        try folder.write("Moon.mid", "Moon.mp3", "Moon Drums.mp3")
        folder.sync()

        #expect(
            folder.songs == [
                ["Moon.mid", "Moon.mp3", "Moon Drums.mp3"], ["Song.mid", "Song.mp3", "Song Drums.mp3"]
            ]
        )
    }

    @Test(
        "[SR-fbbd81/AK-bszq] finds the drums beside a MIDI file with their name in any order",
        arguments: [
            [["Song Drums.mid", "Song.mp3", "Song Drums.mp3"]],
            [["Song Drums.mid", "Song.mp3"], ["Song Drums.mp3"]],
            [["Song Drums.mid", "Song Drums.mp3"], ["Song.mp3"]]
        ]
    )
    func findsDrumsBesideTheirScore(steps: [[String]]) throws {
        var folder: TestFolder = .init()
        for paths: [String] in steps {
            for path: String in paths {
                try folder.write(path)
            }
            folder.sync()
        }
        folder.sync()

        #expect(folder.songs == [["Song Drums.mid", "Song.mp3", "Song Drums.mp3"]])
        #expect(folder.waiting.isEmpty)
    }

    @Test("[SR-05a410/AK-v9hz] leaves the files out that a deleted song did not use")
    func leavesNeedlessFiles() throws {
        var folder: TestFolder = .init()
        try folder.write("Song.mid", "Song.mp3", "Song.wav")
        folder.sync()
        #expect(folder.waiting == ["Song.mp3": .surplus])
        folder.deleteSongs(besides: [])

        #expect(folder.sync() == 0)
        #expect(folder.waiting == ["Song.mid": .deleted, "Song.mp3": .deleted, "Song.wav": .deleted])
    }

    @Test("[SR-24dfa5/AK-gkc3] moves a song to its new album if a file stays that it does not use")
    func movesWithoutNeedlessFiles() throws {
        var folder: TestFolder = .init()
        try folder.write("Album/Song.mid", "Album/Song.mp3", "Album/Song.wav")
        folder.sync()
        try folder.move("Album/Song.mid", to: "Better/Song.mid")
        try folder.move("Album/Song.wav", to: "Better/Song.wav")

        #expect(folder.follow().map(\.newAlbum) == ["Better"])
        #expect(folder.sync() == 0)
    }

    @Test("[SR-fbd483/AK-p90g] says that a song had a newer recording than the one in the folder")
    func namesOlderRecording() throws {
        var folder: TestFolder = .init()
        try folder.write("Backup/Song.wav", "Song.mid", "Song.mp3")
        folder.sync()
        try folder.move("Song.mp3", to: nil)
        try folder.move("Backup/Song.wav", to: "Song.wav")

        #expect(folder.sync() == 0)
        #expect(folder.waiting == ["Song.wav": .older])
    }
}
