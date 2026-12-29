import Testing

import struct Foundation.UUID

@testable import SongFolder

/// Checks which file a song uses after somebody has chosen one, beside others that fit as well.
@Suite("Files beside a chosen one")
struct ChoiceTests {
    /// A folder with a song in the library.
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

    /// Returns the files of the songs that the library made besides the one that it had.
    private func newSongs() -> [[String?]] { folder.songs.filter { files in files.first != "Song.mid" } }

    @Test("[SR-9930eb/AK-cfnf] keeps the recording without drums, also beside one of everything")
    mutating func keepsBandWithoutDrums() throws {
        try folder.write("Inst.mid", "Moon Drums.mp3", "Moon wo Drums.mp3", "Moon.mp3")
        let finder: SuggestionFinder = .init(songs: [], facts: [:])
        let suggestion: SongChange = try #require(finder.suggestions(for: folder.plan.unplaced).first)

        var listening: TestFolder = folder
        try listening.listen(
            to: [
                "Moon.mp3": Sound(scores: ["Inst.mid"], parts: ["Moon Drums.mp3", "Moon wo Drums.mp3"]),
                "Moon Drums.mp3": Sound(scores: ["Inst.mid"]), "Moon wo Drums.mp3": Sound()
            ]
        )
        folder.decide(suggestion)

        for var other: TestFolder in [folder, listening] {
            #expect(other.sync() == 1)
            #expect(other.songs.first == ["Inst.mid", "Moon wo Drums.mp3", "Moon Drums.mp3"])
            #expect(other.sync() == 0)
            #expect(other.waiting == ["Moon.mp3": .surplus])
        }
    }

    @Test("[SR-9930eb/AK-nwb0] [SR-9930eb/AK-xzh9] keeps a choice, also between two files that both go on")
    mutating func keepsChoiceAfterExport() throws {
        try folder.announce("Idea.mid")
        try decide("Idea.mid", as: .score)
        try folder.write("Song.mid")
        folder.sync()
        try folder.fetch("Idea.mid")

        folder.sync()
        try folder.write("Idea.mid", "Song.mid")
        folder.sync()

        #expect(folder.songs == [["Idea.mid", "Song.mp3", nil]])
        #expect(folder.waiting == ["Song.mid": .surplus])

        // The other way round, it is a choice, too.
        let file: FolderFile = try #require(folder.plan.choosable.first)
        folder.decide(SongChange([.score: file], for: song))
        folder.sync()
        try folder.write("Song.mid", "Idea.mid")
        folder.sync()
        #expect(folder.songs == [["Song.mid", "Song.mp3", nil]])
        #expect(folder.waiting == ["Idea.mid": .surplus])
    }

    @Test("[SR-9930eb/AK-nwb0] leaves the file before the choice, also in another format")
    mutating func leavesFileBefore() throws {
        try folder.write("Idea.mp3")
        try decide("Idea.mp3", as: .band)
        folder.sync()

        try folder.write("Idea.wav", "Song.wav")
        folder.sync()
        #expect(folder.songs == [["Song.mid", "Idea.wav", nil]])

        try folder.move("Idea.wav", to: nil)
        try folder.write("Song.wav")
        #expect(folder.sync() == 0)
        #expect(folder.waiting == ["Idea.mp3": .older, "Song.mp3": .older, "Song.wav": .older])
    }

    @Test("[SR-9930eb/AK-xzh9] keeps a choice against a file with the same name and a time in the future")
    mutating func keepsChoiceAgainstWrongClock() throws {
        try folder.write("Song.wav")
        try folder.writeAhead("Song.mp3")
        folder.sync()
        #expect(folder.songs == [["Song.mid", "Song.mp3", nil]])

        folder.decide(SongChange([.band: try #require(folder.plan.choosable.first)], for: song))
        #expect(folder.sync() == 1)

        #expect(folder.sync() == 0)
        #expect(folder.songs == [["Song.mid", "Song.wav", nil]])
        #expect(folder.waiting == ["Song.mp3": .surplus])
    }

    @Test("[SR-9930eb/AK-qgys] takes a new file with the name of the song, also if a newer one never arrives")
    mutating func takesExportThatArrives() throws {
        try folder.write("Idea.mp3")
        try decide("Idea.mp3", as: .band)
        folder.sync()
        try folder.write("Song wo Drums.mp3")
        try folder.announce("Song wo Drums.wav")
        folder.sync()

        try folder.move("Song wo Drums.wav", to: nil)
        folder.sync()

        #expect(folder.songs == [["Song.mid", "Song wo Drums.mp3", nil]])
    }

    @Test("[SR-9930eb/AK-z23c] keeps the file after the chosen one and leaves all earlier ones")
    mutating func keepsFileAfterChoice() throws {
        try folder.write("Idea.mp3")
        try decide("Idea.mp3", as: .band)
        folder.sync()
        try folder.write("Song wo Drums.mp3")
        folder.sync()

        for paths: [String] in [["Song wo Drums.mp3", "Idea.mp3", "Song.mp3"], ["Song.mp3", "Idea.mp3"]] {
            for path: String in paths {
                try folder.write(path)
            }
            folder.sync()
            #expect(folder.sync() == 0)
            #expect(folder.songs == [["Song.mid", "Song wo Drums.mp3", nil]])
            #expect(folder.waiting == ["Idea.mp3": .surplus, "Song.mp3": .surplus])
        }
    }

    @Test("[SR-9930eb/AK-rd9q] knows the chosen file under the name of the one that the song left")
    mutating func followsNameOfLeftFile() throws {
        try folder.write("Idea.mp3")
        try decide("Idea.mp3", as: .band)
        folder.sync()
        try folder.move("Song.mp3", to: nil)
        try folder.move("Idea.mp3", to: "Song.mp3")

        #expect(folder.follow().isEmpty)
        #expect(folder.sync() == 0)
        #expect(folder.waiting.isEmpty)

        try folder.write("Song.mp3")
        #expect(folder.follow().isEmpty)
        #expect(folder.sync() == 1)
        #expect(folder.songs == [["Song.mid", "Song.mp3", nil]])
    }

    @Test("[SR-9930eb/AK-gvpz] takes a chosen file in another format for the same part")
    mutating func keepsPartInOtherFormat() throws {
        try folder.write("Bounce.wav", "Bounce.mp3")
        try decide("Bounce.mp3", as: .drums)
        folder.sync()
        #expect(folder.sync() == 0)
        #expect(folder.songs == [["Song.mid", "Song.mp3", "Bounce.mp3"]])
        #expect(folder.waiting == ["Bounce.wav": .surplus])

        try folder.write("Bounce.aif")
        folder.sync()

        #expect(folder.songs == [["Song.mid", "Song.mp3", "Bounce.aif"]])
        try folder.move("Bounce.mp3", to: nil)
        #expect(folder.sync() == 0)
    }

    @Test("[SR-9930eb/AK-gvpz] never falls back to an older file when the chosen one is gone")
    mutating func neverFallsBack() throws {
        try folder.write("Idea Drums.mp3", "Idea.mp3", "Idea.mid")
        let files: [SongPart: FolderFile] = [
            .drums: try #require(folder.plan.changes.first?.files[.band]),
            .score: try #require(folder.plan.changes.first?.files[.score])
        ]
        folder.decide(SongChange(files, for: nil))
        folder.sync()
        try folder.write("Idea.wav")
        folder.sync()
        #expect(newSongs() == [["Idea.mid", nil, "Idea.wav"]])

        try folder.move("Idea.mp3", to: nil)

        #expect(folder.sync() == 0)
    }

    @Test("[SR-9930eb/AK-tj9g] goes by the names again if the app could not read the chosen file")
    mutating func forgetsDamagedChoice() throws {
        try folder.write("Song wo Drums.mp3")
        folder.sync()
        try folder.write("Idea.mp3")
        try decide("Idea.mp3", as: .band)
        folder.memory.refuse(try #require(folder.plan.changes.first), for: .band)
        folder.sync()

        try folder.write("Song.mp3")

        #expect(folder.sync() == 0)
        #expect(folder.songs == [["Song.mid", "Song wo Drums.mp3", nil]])
        #expect(folder.waiting == ["Idea.mp3": .refused, "Song.mp3": .surplus])

        // A file with the name of the damaged one does not belong to the song for sure.
        try folder.write("Idea.wav")
        #expect(folder.sync() == 0)
        #expect(folder.plan.unplaced.map(\.place.path) == ["Idea.wav"])
        try folder.move("Idea.mp3", to: nil)
        #expect(folder.sync() == 0)

        try folder.write("Idea.mp3")
        #expect(folder.sync() == 1)
        #expect(folder.songs == [["Song.mid", "Idea.mp3", nil]])
    }

    @Test("[SR-9930eb/AK-c4qh] keeps a decision about two files while the list lacks one of them")
    mutating func waitsForBothFiles() throws {
        try folder.write("Idea.mid", "Else.wav")
        let files: [FolderFile] = folder.plan.unplaced
        folder.decide(SongChange([.score: files[1], .band: files[0]], for: nil))

        var incomplete: TestFolder = folder
        try incomplete.move("Else.wav", to: nil)
        #expect(incomplete.sync() == 0)
        #expect(incomplete.decisions.count == 1)
        try incomplete.write("Else.wav")
        #expect(incomplete.sync() == 1)

        #expect(incomplete.songs.first == ["Idea.mid", "Else.wav", nil])
        #expect(incomplete.decisions.isEmpty)
    }

    @Test("[SR-9930eb/AK-jm4z] makes a song of files that a deleted one had")
    mutating func takesFilesOfDeletedSong() throws {
        try folder.write("Inst.mid", "Moon.mp3", "Take.mp3")
        let files: [FolderFile] = folder.plan.unplaced
        folder.decide(SongChange([.score: files[0], .band: files[1], .drums: files[2]], for: nil))
        folder.sync()
        let deleted: UUID = try #require(folder.library.keys.first { other in other != song })
        folder.deleteSongs(besides: [song])
        folder.skip(deleted)
        // The new export brings the files back.
        try folder.write("Take.mp3")
        #expect(folder.plan.unplaced.map(\.place.path) == ["Inst.mid", "Moon.mp3", "Take.mp3"])

        var other: TestFolder = folder
        let open: [FolderFile] = folder.plan.unplaced
        folder.decide(SongChange([.score: open[0], .band: open[1]], for: nil))
        folder.sync()
        #expect(newSongs() == [["Inst.mid", "Moon.mp3", nil]])
        #expect(folder.waiting == ["Take.mp3": .noScore])

        other.decide(SongChange([.score: open[0]], for: song))
        other.sync()
        #expect(other.songs == [["Inst.mid", "Song.mp3", nil]])
        #expect(other.decisions.isEmpty)
    }
}
