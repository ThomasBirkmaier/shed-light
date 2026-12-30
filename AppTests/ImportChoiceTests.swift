import Foundation
import PracticeCore
import SongFolder
import Testing

@testable import ShedLight

/// Checks that a song keeps the files that the drummer chose for it, whatever their names are and what else comes.
@Suite("Chosen files of new songs")
struct ImportChoiceTests {
    /// The files, the library and the new songs.
    private let desk: ImportDesk

    /// The new songs.
    private var tray: ImportTray { desk.tray }
    /// The library with the songs Alpha and Beta.
    private var shelf: SongShelf { desk.shelf }

    /// Prepares a library with two songs.
    init() async throws { desk = try await ImportDesk() }

    @Test("[SR-97ab35/AK-rs7b] adds any recording to a song of the library that gets only recordings")
    func addsToNewRecording() async throws {
        await tray.add([try desk.record("Alpha", clicks: 4)])
        #expect(tray.drafts.map(\.keepsScore) == [true])

        await tray.add(try desk.record("Kit", clicks: 5), as: .drums, for: tray.drafts.first)
        #expect(desk.parts == ["Alpha.wav", "Kit.wav"])
        #expect(tray.leftovers.isEmpty)

        await tray.add(try desk.record("Beta", clicks: 6), as: .band, for: tray.drafts.first)
        #expect(desk.parts == ["Beta.wav", "Kit.wav"])
        #expect(tray.drafts.map(\.title) == ["Alpha"])
        #expect(tray.leftovers.map(\.name) == ["Alpha"])
        let titles: [String] = shelf.library.songs.map(\.title)
        _ = try shelf.add(try #require(tray.ready.first), drumMap: tray.drumMap)
        #expect(shelf.library.songs.map(\.title) == titles)
    }

    @Test("[SR-97ab35/AK-rs7b] makes no new version of another song because of the name of a recording")
    func keepsNewSong() async throws {
        await tray.add([try desk.score("Gamma")])

        await tray.add(try desk.record("Alpha", clicks: 4), as: .band, for: tray.drafts.first)

        #expect(tray.drafts.map(\.earlier?.id) == [nil])
        #expect(tray.drafts.map(\.title) == ["Gamma"])
        #expect(desk.parts == ["Alpha.wav", nil])
    }

    @Test("[SR-97ab35/AK-rrd4] offers the recordings of a folder without a MIDI file")
    func choosesInFolder() async throws {
        let album: URL = desk.folder.url.appending(path: "Album", directoryHint: .isDirectory)
        let score: URL = try desk.score("Album/Alpha")
        let old: ImportTray = desk.folder.tray(for: shelf)
        await old.add([album])
        _ = try shelf.add(try #require(old.ready.first), drumMap: old.drumMap)
        try FileManager.default.removeItem(at: score)
        _ = try desk.record("Album/Alpha", clicks: 4)
        _ = try desk.record("Album/Alpha Drums", clicks: 5)
        await tray.add([album])
        #expect(desk.parts == ["Alpha.wav", "Alpha Drums.wav"])

        try await desk.choose("Alpha Drums", as: .band)
        #expect(desk.parts == ["Alpha Drums.wav", "Alpha.wav"])
        try await desk.choose(nil, as: .drums)
        try await desk.choose(nil, as: .band)

        // The drummer can still choose, but the song gets nothing now.
        #expect(desk.parts == [nil, nil])
        #expect(tray.ready.isEmpty)
        #expect(tray.leftovers.count == 2)
    }

    @Test("[SR-97ab35/AK-bpjb] gives a recording that one song does not use to the MIDI file with its name")
    func findsSongOfRefused() async throws {
        await tray.add([
            try desk.score("One"), try desk.record("One", clicks: 4), try desk.record("Two", clicks: 40)
        ])
        try await desk.choose("Two", as: .drums)
        try await desk.choose(nil, as: .drums)
        #expect(tray.leftovers.map(\.name) == ["Two"])

        await tray.add([try desk.score("Two")])

        #expect(tray.drafts.map(\.files.audio?.lastPathComponent) == ["One.wav", "Two.wav"])
        #expect(tray.leftovers.isEmpty)
    }

    @Test("[SR-97ab35/AK-bpjb] gives a recording that one song does not use to no other song")
    func keepsRefusedApart() async throws {
        await tray.add([
            try desk.score("One"), try desk.record("One", clicks: 4), try desk.record("One Drums", clicks: 5)
        ])
        try await desk.choose(nil, as: .drums)

        await tray.add([try desk.score("Two")])

        #expect(tray.drafts.map(\.files.recordings.count) == [1, 0])
        #expect(tray.leftovers.map(\.name) == ["One Drums"])
    }

    @Test("[SR-97ab35/AK-qzhd] keeps two recordings with the same name in their songs")
    func keepsSameNames() async throws {
        await tray.add([try desk.score("One"), try desk.score("Two")])
        for (index, name): (Int, String) in ["One", "Two"].enumerated() {
            let song: ImportDraft? = tray.drafts.first { draft in draft.title == name }
            await tray.add(try desk.record("\(name)/Drums", clicks: 4 + index), as: .drums, for: song)
        }
        #expect(tray.drafts.compactMap(\.files.drums).map(\.lastPathComponent) == ["Drums.wav", "Drums.wav"])

        // A new export of the song leaves its drums alone, although they have the same name.
        await tray.add([try desk.record("One", clicks: 6)])
        await tray.add(try desk.record("Beat/One", clicks: 7), as: .drums, for: tray.drafts.first)
        let drums: URL? = tray.drafts.first?.files.drums
        #expect(desk.parts == ["One.wav", "One.wav"])
        await tray.add([try desk.record("New/One", clicks: 8)])
        #expect(desk.parts == ["One.wav", "One.wav"])
        #expect(tray.drafts.first?.files.drums == drums)
    }

    @Test("[SR-97ab35/AK-gz7s] still does without a recording when a new version of it comes")
    func keepsRefusal() async throws {
        let files: [URL] = [
            try desk.score("One"), try desk.record("One", clicks: 4), try desk.record("One Drums", clicks: 5)
        ]
        await tray.add(files)
        try await desk.choose(nil, as: .drums)

        await tray.add(files)

        #expect(desk.parts == ["One.wav", nil])
        #expect(tray.leftovers.map(\.name) == ["One Drums"])
    }

    @Test(
        "[SR-97ab35/AK-gz7s] leaves the band of a song in the library when a new version of its new drums comes",
        arguments: [[], ["Rest"]]
    )
    func keepsPartInLibrary(others: [String]) async throws {
        let song: ImportTray = desk.folder.tray(for: shelf, replacing: shelf.library.songs.first?.id)
        await song.add(try desk.record("Kit", clicks: 4), as: .drums, for: nil)

        let files: [URL] = try (["Kit"] + others).enumerated().map { index, name in
            try desk.record(name, clicks: 5 + index)
        }
        await song.add(files)

        let new: SongFiles = try #require(song.drafts.first).files
        #expect(new.audio?.lastPathComponent == others.first.map { name in "\(name).wav" })
        #expect(new.drums?.lastPathComponent == "Kit.wav")
    }

    @Test(
        "[SR-632eae/AK-q4ht] knows the song by its name after a recording that came alone",
        arguments: [["Kit", "Alpha no drums"], ["Alpha no drums", "Kit"]]
    )
    func followsNameWithoutChoice(names: [String]) async throws {
        let song: ImportTray = desk.folder.tray(for: shelf, replacing: shelf.library.songs.first?.id)
        await song.add([try desk.record("Kit", clicks: 4)])

        let files: [URL] = try names.enumerated().map { index, name in
            try desk.record(name, clicks: 5 + index)
        }
        await song.add(files)

        let new: SongFiles = try #require(song.drafts.first).files
        #expect(new.recordings.map(\.lastPathComponent) == ["Alpha no drums.wav", "Kit.wav"])
    }

    @Test("[SR-97ab35/AK-gz7s] keeps a recording as the song although its name says that it holds the drums")
    func keepsBandWithNameOfDrums() async throws {
        let song: ImportTray = desk.folder.tray(for: shelf, replacing: shelf.library.songs.first?.id)
        await song.add(try desk.record("Alpha Drums", clicks: 4), as: .band, for: nil)

        await song.add([try desk.record("Alpha Drums", clicks: 5)])

        let files: SongFiles = try #require(song.drafts.first).files
        #expect(files.audio?.lastPathComponent == "Alpha Drums.wav")
        #expect(files.drums == nil)
    }

    @Test("[SR-046978/AK-x76r] gives the title of a song to no other one with its earlier MIDI file")
    func keepsTitleApart() async throws {
        await tray.add([try desk.score("Song"), try desk.record("Song", clicks: 4)])
        try #require(tray.drafts.first).title = "Ember"
        await tray.add(try desk.score("Fixed"), as: .score, for: tray.drafts.first)

        await tray.add([try desk.score("Song")])

        #expect(tray.drafts.map(\.title) == ["Ember", "Song"])
    }

    @Test("[SR-175d1b/AK-v2t0] sorts files that come one after the other like files that come together")
    func sortsOneByOne() async throws {
        let names: [String] = ["One", "Two"]
        for (index, name): (Int, String) in names.enumerated() {
            await tray.add([try desk.record(name, clicks: 16 + index)])
        }
        await tray.add([try desk.score("One")])
        await tray.add([try desk.score("Two")])

        #expect(tray.drafts.map(\.files.audio?.lastPathComponent) == ["One.wav", "Two.wav"])
        #expect(tray.drafts.allSatisfy { draft in draft.files.drums == nil })
    }

    @Test("[SR-97ab35/AK-rrd4] keeps the files of the library if the drummer wants none of the new ones")
    func keepsLibrary() async throws {
        let song: ImportTray = desk.folder.tray(for: shelf, replacing: shelf.library.songs.first?.id)
        await song.add([try desk.record("New", clicks: 4)])
        #expect(song.ready.count == 1)

        await song.choose(nil, as: .band, for: try #require(song.drafts.first))

        #expect(song.drafts.map(\.isNew) == [false])
        #expect(song.ready.isEmpty)
        #expect(song.leftovers.map(song.advice) == ["“New” is not used. You can choose it above."])

        // A file that comes later counts again.
        await song.add([try desk.record("Newer", clicks: 5)])
        #expect(song.drafts.first?.files.audio?.lastPathComponent == "Newer.wav")
        #expect(song.ready.count == 1)
    }

    @Test("[SR-97ab35/AK-qmz7] says so if the app cannot read the recording of the song next to its drums")
    func reportsDamagedRecording() async throws {
        let damaged: URL = try desk.folder.write([0], to: "One.wav")
        await tray.add([try desk.score("One"), damaged, try desk.record("One Drums", clicks: 5)])

        #expect(desk.parts == ["One.wav", "One Drums.wav"])
        #expect(tray.ready.isEmpty)
        guard case .failed(let reason) = try #require(tray.drafts.first).state else {
            Issue.record("The app does not say that it cannot read the recording.")
            return
        }
        #expect(!reason.isEmpty)

        try await desk.choose(nil, as: .band)
        #expect(tray.ready.map(\.title) == ["One"])
        #expect(desk.parts == [nil, "One Drums.wav"])
    }

    @Test("[SR-97ab35/AK-n87d] leaves the songs where they are when the drummer chooses files")
    func keepsOrder() async throws {
        await tray.add([try desk.score("One"), try desk.score("Two")])
        await tray.add(try desk.record("Zero", clicks: 4), as: .band, for: tray.drafts.first)
        await tray.add(try desk.record("Any", clicks: 5), as: .band, for: tray.drafts.last)

        #expect(tray.drafts.map(\.files.midi.lastPathComponent) == ["One.mid", "Two.mid"])
    }
}
