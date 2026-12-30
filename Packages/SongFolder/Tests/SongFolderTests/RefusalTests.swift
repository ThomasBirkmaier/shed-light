import Testing

import struct Foundation.UUID

@testable import SongFolder

/// Checks what the app does with drum maps and with files that it cannot read.
@Suite("Drum maps and damaged files")
struct RefusalTests {
    @Test(
        "[SR-99dc5e/AK-kx0n] [SR-99dc5e/AK-xtxr] [SR-99dc5e/AK-p44g] takes a drum map for the songs below it")
    func takesDrumMaps() throws {
        var folder: TestFolder = .init()
        try folder.write("Album/Song/Song.mid", "Album/Song/Song.mp3", "Other/Song.mid", "Other/Song.mp3")
        folder.sync()
        try folder.write("Album/Kit.AD2Map", "All.AD2Map")

        let maps: [FolderFile] = folder.plan.drumMaps
        #expect(maps.map(\.place.path) == ["All.AD2Map", "Album/Kit.AD2Map"])
        #expect(maps.map { map in folder.memory.songs(below: map.place.folders).count } == [2, 1])

        for map: FolderFile in maps {
            folder.memory.remember(drumMap: map)
        }
        #expect(folder.plan.drumMaps.isEmpty)
        try folder.announce("All.AD2Map")
        #expect(folder.plan.drumMaps.isEmpty)
        #expect(folder.plan.missing.map(\.path) == ["All.AD2Map"])
        #expect(folder.waiting == ["All.AD2Map": .loading])
    }

    @Test("[SR-99dc5e/AK-gkdf] takes only the newest drum map of a folder")
    func takesNewestDrumMap() throws {
        var folder: TestFolder = .init()
        try folder.write("New.AD2Map", "Old.AD2Map", "New.AD2Map")

        #expect(folder.plan.drumMaps.map(\.place.path) == ["New.AD2Map"])
        folder.memory.remember(drumMap: try #require(folder.plan.drumMaps.first))
        #expect(folder.plan.drumMaps.isEmpty)
    }

    @Test("[SR-99dc5e/AK-s8ym] takes a drum map again only when it comes to the top")
    func takesMovedDrumMap() throws {
        var folder: TestFolder = .init()
        try folder.write("Album/Kit.AD2Map")
        folder.memory.remember(drumMap: try #require(folder.plan.drumMaps.first))

        try folder.move("Album/Kit.AD2Map", to: "Better/Kit.AD2Map")
        _ = folder.follow()
        #expect(folder.plan.drumMaps.isEmpty)

        try folder.move("Better/Kit.AD2Map", to: "Kit.AD2Map")
        _ = folder.follow()
        #expect(folder.plan.drumMaps.map(\.place.path) == ["Kit.AD2Map"])
        folder.memory.remember(drumMap: try #require(folder.plan.drumMaps.first))

        try folder.move("Kit.AD2Map", to: "Drums.AD2Map")
        _ = folder.follow()
        #expect(folder.plan.drumMaps.isEmpty)
    }

    @Test(
        "[SR-ca8487/AK-psm7] [SR-ca8487/AK-xtzm] [SR-fbd483/AK-mxbd] waits for a better version of a damaged file"
    )
    func waitsForBetterVersion() throws {
        var folder: TestFolder = .init()
        try folder.write("Song.mid", "Song.mp3")
        folder.memory.refuse(try #require(folder.plan.changes.first), for: .score)

        #expect(folder.sync() == 0)
        #expect(folder.waiting == ["Song.mid": .refused, "Song.mp3": .noScore])

        try folder.write("Song.mid")
        #expect(folder.sync() == 1)
        #expect(folder.waiting.isEmpty)
        #expect(folder.songs == [["Song.mid", "Song.mp3", nil]])
    }

    @Test("[SR-ca8487/AK-bnnp] keeps the notes of a song whose new MIDI file is damaged")
    func keepsNotes() throws {
        var folder: TestFolder = .init()
        try folder.write("Song.mid", "Song.mp3")
        folder.sync()
        try folder.write("Song.mid")
        folder.memory.refuse(try #require(folder.plan.changes.first), for: .score)

        #expect(folder.sync() == 0)
        #expect(folder.waiting == ["Song.mid": .refused])

        try folder.write("Song.mid")
        #expect(folder.plan.changes.map(\.song) == Array(folder.library.keys))
    }

    @Test("[SR-ca8487/AK-g3cm] tries a damaged file of a song again if the drummer asks for all songs")
    func triesAgain() throws {
        var folder: TestFolder = .init()
        try folder.write("Song.mid", "Song.wav", "Song.mp3")
        folder.sync()
        try folder.write("Song.mp3")
        folder.memory.refuse(try #require(folder.plan.changes.first), for: .band)
        #expect(folder.sync() == 0)

        folder.memory.forgetFiles(besidesThoseOf: Set(folder.library.keys))
        #expect(folder.follow().isEmpty)
        var other: TestFolder = folder

        // It is still damaged, and the older recording still stays out.
        folder.memory.refuse(try #require(folder.plan.changes.first), for: .band)
        #expect(folder.sync() == 0)
        #expect(folder.waiting == ["Song.mp3": .refused, "Song.wav": .surplus])
        try folder.move("Song.mp3", to: nil)
        #expect(folder.sync() == 0)

        // The app can read it now.
        #expect(other.sync() == 1)
        #expect(other.sync() == 0)
        #expect(other.waiting == ["Song.wav": .surplus])
    }

    @Test("[SR-ca8487/AK-s21t] takes the good file that comes together with a damaged one")
    func takesGoodFile() throws {
        var folder: TestFolder = .init()
        try folder.write("Song.mid", "Song.mp3")
        folder.sync()
        try folder.write("Song.mid", "Song.mp3")
        folder.memory.refuse(try #require(folder.plan.changes.first), for: .score)

        #expect(folder.plan.changes.map(\.files.keys).map(Array.init) == [[.band]])
        #expect(folder.sync() == 1)
        #expect(folder.waiting == ["Song.mid": .refused])
    }

    @Test("[SR-ca8487/AK-p91v] takes a good file in another format in place of a damaged one")
    func takesOtherFile() throws {
        var folder: TestFolder = .init()
        try folder.write("Song.mid", "Song.wav")
        folder.memory.refuse(try #require(folder.plan.changes.first), for: .band)
        #expect(folder.waiting == ["Song.mid": .noRecording, "Song.wav": .refused])

        try folder.write("Song.mp3")

        #expect(folder.sync() == 1)
        #expect(folder.songs == [["Song.mid", "Song.mp3", nil]])
        #expect(folder.waiting == ["Song.wav": .refused])
    }

    @Test("[SR-ca8487/AK-s21t] takes a good export that came just before a damaged one")
    func takesExportBeforeDamagedOne() throws {
        var folder: TestFolder = .init()
        try folder.write("Song.mid", "Song.mp3")
        folder.sync()
        try folder.write("Song.wav", "Song.mp3")
        folder.memory.refuse(try #require(folder.plan.changes.first), for: .band)

        #expect(folder.sync() == 1)

        #expect(folder.songs == [["Song.mid", "Song.wav", nil]])
        #expect(folder.waiting == ["Song.mp3": .refused])
    }

    @Test("[SR-ca8487/AK-bnnp] never falls back to an older file because a newer one is damaged")
    func skipsOlderFile() throws {
        var folder: TestFolder = .init()
        try folder.write("Song.mid", "Song.mp3", "Song.wav")
        folder.sync()
        try folder.write("Song.wav")
        folder.memory.refuse(try #require(folder.plan.changes.first), for: .band)

        #expect(folder.plan.changes.isEmpty)
        #expect(folder.waiting == ["Song.mp3": .surplus, "Song.wav": .refused])
    }

    @Test("[SR-05a410/AK-q9mh] reads a good version that came before the song was deleted")
    func readsGoodVersionOfDeletedSong() throws {
        var folder: TestFolder = .init()
        try folder.write("Song.mid", "Song.mp3")
        folder.sync()
        let song: UUID = try #require(folder.library.keys.first)
        try folder.write("Song.mp3")
        folder.memory.refuse(try #require(folder.plan.changes.first), for: .band)
        try folder.write("Song.mp3")
        folder.deleteSongs(besides: [])
        folder.skip(song)
        #expect(folder.sync() == 0)
        #expect(folder.waiting == ["Song.mid": .deleted, "Song.mp3": .deleted])

        try folder.write("Song.mid")

        #expect(folder.sync() == 1)
        #expect(folder.songs == [["Song.mid", "Song.mp3", nil]])
    }

    @Test("[SR-7a013c/AK-nwjj] keeps the newest drum map while the list of files lacks it")
    func keepsMissingDrumMap() throws {
        var folder: TestFolder = .init()
        try folder.write("Old.AD2Map", "New.AD2Map")
        folder.memory.remember(drumMap: try #require(folder.plan.drumMaps.first))

        try folder.move("New.AD2Map", to: nil)
        #expect(folder.plan.drumMaps.isEmpty)

        try folder.write("Old.AD2Map")
        #expect(folder.plan.drumMaps.map(\.place.path) == ["Old.AD2Map"])
    }

    @Test("[SR-ca8487/AK-psm7] [SR-fbd483/AK-mxbd] does not read a damaged drum map twice")
    func refusesDrumMap() throws {
        var folder: TestFolder = .init()
        try folder.write("Kit.AD2Map")
        folder.memory.refuse(drumMap: try #require(folder.plan.drumMaps.first))

        #expect(folder.plan.drumMaps.isEmpty)
        #expect(folder.waiting == ["Kit.AD2Map": .refused])
        folder.memory.forgetFiles(besidesThoseOf: [])
        #expect(folder.plan.drumMaps.count == 1)
    }

    @Test("[SR-99dc5e/AK-rscw] takes the newest drum map that it can read")
    func takesGoodDrumMap() throws {
        var folder: TestFolder = .init()
        try folder.write("Good.AD2Map", "Damaged.AD2Map")
        folder.memory.refuse(drumMap: try #require(folder.plan.drumMaps.first))

        var other: TestFolder = folder
        try other.move("Damaged.AD2Map", to: nil)
        #expect(other.plan.drumMaps.map(\.place.path) == ["Good.AD2Map"])

        #expect(folder.plan.drumMaps.map(\.place.path) == ["Good.AD2Map"])
        folder.memory.remember(drumMap: try #require(folder.plan.drumMaps.first))
        #expect(folder.plan.drumMaps.isEmpty)
        #expect(folder.waiting == ["Damaged.AD2Map": .refused])
    }

    @Test("[SR-7a013c/AK-nwjj] never falls back to an older drum map because the new version is damaged")
    func keepsLastDrumMap() throws {
        var folder: TestFolder = .init()
        try folder.write("Old.AD2Map", "Kit.AD2Map")
        folder.memory.remember(drumMap: try #require(folder.plan.drumMaps.first))
        for _: Int in 0..<2 {
            try folder.write("Kit.AD2Map")
            folder.memory.refuse(drumMap: try #require(folder.plan.drumMaps.first))
        }
        #expect(folder.plan.drumMaps.isEmpty)

        try folder.move("Kit.AD2Map", to: nil)
        #expect(folder.plan.drumMaps.isEmpty)

        try folder.write("Old.AD2Map")
        #expect(folder.plan.drumMaps.map(\.place.path) == ["Old.AD2Map"])
    }

    @Test("[SR-ca8487/AK-psm7] keeps the last good version while a damaged one is missing")
    func keepsGoodVersion() throws {
        var folder: TestFolder = .init()
        try folder.write("Song.mid", "Song.mp3", "Song.wav")
        folder.sync()
        #expect(folder.songs == [["Song.mid", "Song.wav", nil]])
        for _: Int in 0..<2 {
            try folder.write("Song.wav")
            folder.memory.refuse(try #require(folder.plan.changes.first), for: .band)
        }

        try folder.move("Song.wav", to: nil)

        #expect(folder.sync() == 0)
        #expect(folder.waiting == ["Song.mp3": .older])
    }
}
