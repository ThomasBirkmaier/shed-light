import Testing

import struct Foundation.UUID

@testable import SongFolder

/// Checks which song gets a file whose name says too little to tell it surely.
@Suite("Files that could belong to several songs")
struct PartNameOnlyTests {
    /// Returns a folder with the files of songs that the library has.
    private static func folder(with paths: [String]) throws -> TestFolder {
        var folder: TestFolder = .init()
        for path: String in paths {
            try folder.write(path)
        }
        folder.sync()
        return folder
    }

    @Test(
        "[SR-fbbd81/AK-kwtf] gives \"Drums\" to no song that may not be meant",
        arguments: [
            (["One.mid", "One.mp3", "Two.mid", "Two.mp3"], []), (["One.mid", "One.mp3", "One Drums.mp3"], []),
            (["One.mid", "One.mp3"], ["One.mid", "One.mp3"])
        ]
    )
    func leavesDrums(paths: [String], gone: [String]) throws {
        var folder: TestFolder = try Self.folder(with: paths)
        for path: String in gone {
            try folder.move(path, to: nil)
        }
        try folder.write("Drums.mp3")

        #expect(folder.sync() == 0)
        #expect(folder.waiting == ["Drums.mp3": .noScore])
    }

    @Test("[SR-fbbd81/AK-m7gv] gives a recording to none of two songs with its name")
    func leavesNamesakes() throws {
        var folder: TestFolder = try Self.folder(with: ["Song.mid", "Song.mp3"])
        try folder.write("Else.mid", "Song.wav")
        folder.decide(
            SongChange([.score: try folder.file("Else.mid"), .band: try folder.file("Song.wav")], for: nil)
        )
        folder.sync()
        try folder.write("Song Drums.wav")

        #expect(folder.songs.count == 2)
        #expect(folder.sync() == 0)
        #expect(folder.waiting == ["Song Drums.wav": .noScore])
    }

    @Test("[SR-7a013c/AK-nwjj] keeps a recording that is missing if another one is no newer")
    func keepsMissingRecording() throws {
        var folder: TestFolder = try Self.folder(with: ["Song.mid", "Song.mp3"])
        // The song has never had this one, so only its time speaks against it.
        try folder.copy("Song.mp3", to: "Song.wav")
        try folder.move("Song.mp3", to: nil)

        #expect(folder.sync() == 0)
        #expect(folder.songs == [["Song.mid", "Song.mp3", nil]])
    }

    @Test("[SR-24dfa5/AK-h4nn] follows a song to another folder, not to a copy with another name there")
    func followsName() throws {
        var folder: TestFolder = try Self.folder(with: ["Album/Song.mid", "Album/Song.mp3"])
        try folder.copy("Album/Song.mp3", to: "New/Backup.mp3")
        try folder.move("Album/Song.mp3", to: "New/Song.mp3")
        try folder.move("Album/Song.mid", to: "New/Song.mid")

        #expect(folder.follow().map(\.newAlbum) == ["New"])
        #expect(folder.sync() == 0)
        #expect(folder.waiting == ["New/Backup.mp3": .noScore])
    }

    @Test("[SR-9930eb/AK-gvpz] follows a chosen file whose name comes again in small letters")
    func followsOtherCase() throws {
        var folder: TestFolder = try Self.folder(with: ["Song.mid", "Song.mp3"])
        let song: UUID = try #require(folder.library.keys.first)
        try folder.write("Bounce.mp3")
        folder.decide(SongChange([.drums: try folder.file("Bounce.mp3")], for: song))
        folder.sync()
        try folder.write("bounce.wav")
        folder.sync()

        #expect(folder.songs == [["Song.mid", "Song.mp3", "bounce.wav"]])
    }
}
