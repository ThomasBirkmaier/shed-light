import Testing

import struct Foundation.UUID

@testable import SongFolder

/// Checks how a song follows the names of its files.
@Suite("New names of files")
struct FileNameTests {
    /// The names of the files at first.
    private static let old: FileNames = .init([
        .band: "Moon.mp3", .drums: "Moon Drums.mp3", .score: "Moon.mid"
    ])

    @Test("[SR-24dfa5/AK-xwdp] finds the files with other names than the library knows")
    func findsNewNames() throws {
        var folder: TestFolder = .init()
        try folder.write("Moon.mid", "Moon.mp3", "Moon Drums.mp3")
        folder.sync()
        let song: UUID = try #require(folder.library.keys.first)
        #expect(folder.filesWithOtherNames(of: song, than: Self.old).isEmpty)

        try folder.move("Moon.mp3", to: "Luna.mp3")
        #expect(folder.filesWithOtherNames(of: song, than: Self.old).isEmpty)
        _ = folder.follow()

        #expect(folder.filesWithOtherNames(of: song, than: Self.old) == [.band: "Luna.mp3"])
        #expect(folder.filesWithOtherNames(of: song, than: FileNames([.drums: "Moon Drums.mp3"])).count == 2)
        #expect(folder.filesWithOtherNames(of: UUID(), than: Self.old).isEmpty)
    }

    @Test("[SR-24dfa5/AK-kv57] looks only at files that the song has in this version")
    func leavesOtherVersions() throws {
        var folder: TestFolder = .init()
        try folder.write("Moon.mid", "Moon.mp3")
        folder.sync()
        let song: UUID = try #require(folder.library.keys.first)
        let none: FileNames = .init([:])

        try folder.write("Moon.mp3")
        #expect(folder.filesWithOtherNames(of: song, than: none) == [.score: "Moon.mid"])

        try folder.write("Moon.wav")
        folder.sync()
        #expect(folder.filesWithOtherNames(of: song, than: none) == [.band: "Moon.wav", .score: "Moon.mid"])
    }

    @Test("[SR-24dfa5/AK-jcbb] names the song after its files once none has the old name")
    func namesSong() {
        let new: FileNames = .init([
            .band: "Luna (live) without drums.mp3", .drums: "Luna Drums.mp3", .score: "Luna.mid"
        ])

        #expect(new.newName(ofSong: "Moon", after: Self.old) == "Luna (live)")
        #expect(FileNames([:]).newName(ofSong: "Moon", after: Self.old) == nil)
    }

    @Test("[SR-24dfa5/AK-m58w] keeps the name while a file has it")
    func waitsForLastFile() {
        let new: FileNames = .init([
            .band: "Luna.mp3", .drums: "Luna Drums.mp3", .score: "Moon.mid"
        ])

        #expect(new.newName(ofSong: "Moon", after: Self.old) == nil)
    }

    @Test("[SR-24dfa5/AK-kv57] takes the new name from a file that was called like the song")
    func leavesOtherNames() {
        let mixed: FileNames = .init([.band: "Other.mp3", .drums: "Moon Drums.mp3", .score: "Moon.mid"])
        let new: FileNames = .init([.band: "Other.mp3", .score: "Luna.mid"])

        #expect(new.newName(ofSong: "Moon", after: mixed) == "Luna")
    }

    @Test("[SR-24dfa5/AK-ty4z] keeps a name that did not come from the files")
    func keepsOtherName() {
        #expect(FileNames([.band: "Luna.mp3"]).newName(ofSong: "Sun", after: Self.old) == nil)
    }
}
