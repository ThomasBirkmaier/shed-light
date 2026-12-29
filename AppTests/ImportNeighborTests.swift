import Foundation
import PracticeCore
import SongFolder
import Testing

@testable import ShedLight

/// Checks that a choice for one new song changes neither the other songs nor what nobody asked for.
@Suite("Songs beside a chosen one")
struct ImportNeighborTests {
    /// The files, the library and the new songs.
    private let desk: ImportDesk

    /// The new songs.
    private var tray: ImportTray { desk.tray }
    /// The names of the files of each song: the notes, the song and the drums.
    private var songs: [[String?]] {
        tray.drafts.map { draft in
            [draft.files.midi, draft.files.audio, draft.files.drums].map { file in
                file?.deletingPathExtension().lastPathComponent
            }
        }
    }

    /// Prepares a library with two songs.
    init() async throws { desk = try await ImportDesk() }

    @Test("[SR-97ab35/AK-n87d] keeps the files of the other songs when the drummer chooses files for one")
    func keepsOtherSongs() async throws {
        await tray.add([
            try desk.score("One"), try desk.record("One", clicks: 4), try desk.score("Two"),
            try desk.record("Track", clicks: 40)
        ])
        #expect(songs == [["One", "One", nil], ["Two", "Track", nil]])

        try await desk.choose(nil, as: .band)

        #expect(songs == [["One", nil, nil], ["Two", "Track", nil]])
        #expect(tray.leftovers.map(\.name) == ["One"])
    }

    @Test("[SR-97ab35/AK-n87d] keeps a new recording of a song in the library away from the other songs")
    func keepsLibrarySong() async throws {
        await tray.add([
            try desk.score("One"), try desk.record("One", clicks: 4), try desk.score("Two"),
            try desk.record("Alpha", clicks: 40), try desk.record("Take 1", clicks: 50),
            try desk.record("Take 2", clicks: 60)
        ])
        let before: [[String?]] = songs
        #expect(before == [["One", "One", nil], ["Two", nil, nil], ["notes", "Alpha", nil]])

        try await desk.choose("Take 1", as: .drums)

        #expect(songs == [["One", "One", "Take 1"]] + before.dropFirst())
        #expect(tray.leftovers.map(\.name) == ["Take 2"])
    }

    @Test("[SR-97ab35/AK-n87d] takes only the chosen recording of another song")
    func takesOnlyChosenFile() async throws {
        await tray.add([
            try desk.score("One"), try desk.score("Two"), try desk.record("Two", clicks: 4),
            try desk.record("Two Drums", clicks: 5)
        ])

        await tray.add(try desk.record("Two Drums", clicks: 5), as: .drums, for: tray.drafts.first)

        #expect(songs == [["One", nil, "Two Drums"], ["Two", "Two", nil]])

        await tray.add([try desk.record("Alpha", clicks: 6)])
        await tray.add(try desk.record("Alpha Drums", clicks: 7), as: .drums, for: tray.drafts.first)
        #expect(songs == [["One", nil, "Alpha Drums"], ["Two", "Two", "Two Drums"], ["notes", "Alpha", nil]])
    }

    @Test("[SR-97ab35/AK-n87d] keeps both recordings of a song when another one gets a namesake")
    func keepsNamesake() async throws {
        await tray.add([
            try desk.score("One"), try desk.score("Two"), try desk.record("Two no drums", clicks: 4),
            try desk.record("Two Drums", clicks: 5)
        ])

        await tray.add(try desk.record("Other/Two no drums", clicks: 6), as: .band, for: tray.drafts.first)

        #expect(songs == [["One", "Two no drums", nil], ["Two", "Two no drums", "Two Drums"]])
        #expect(tray.leftovers.isEmpty)
    }

    @Test("[SR-97ab35/AK-n87d] finds the song of other files after the drummer has chosen those of one")
    func findsNextSong() async throws {
        await tray.add([try desk.score("One")])
        await tray.add(try desk.record("Bounce", clicks: 4), as: .band, for: tray.drafts.first)

        await tray.add([try desk.score("Two"), try desk.record("Mix", clicks: 40)])

        #expect(songs == [["One", "Bounce", nil], ["Two", "Mix", nil]])
    }

    @Test("[SR-97ab35/AK-gz7s] knows a song of the library by its name there and not by that of its copies")
    func knowsLibraryName() async throws {
        await tray.add([try desk.record("Alpha", clicks: 4)])
        await tray.add(try desk.record("Final", clicks: 5), as: .band, for: tray.drafts.first)

        await tray.add([try desk.score("Notes"), try desk.record("Notes", clicks: 40)])
        #expect(songs == [["notes", "Final", nil], ["Notes", "Notes", nil]])

        await tray.add([try desk.score("Alpha")])
        #expect(songs == [["Alpha", "Final", nil], ["Notes", "Notes", nil]])
        #expect(tray.drafts.map(\.earlier?.title) == ["Alpha", nil])
    }

    @Test("[SR-97ab35/AK-d5n9] calls a song by the name of a file if that says only the part")
    func namesSong() async throws {
        await tray.add([try desk.score("Drums")])

        await tray.add(try desk.record("Playback", clicks: 4), as: .band, for: tray.drafts.first)

        #expect(tray.drafts.map(\.title) == ["Playback"])
    }

    @Test("[SR-97ab35/AK-rrd4] changes only the chosen part of a new version of a song")
    func changesOnlyChosenPart() async throws {
        let alpha: LibrarySong.ID? = desk.shelf.library.songs.first?.id
        let song: ImportTray = desk.folder.tray(for: desk.shelf, replacing: alpha)
        await song.add([
            try desk.score("Bass"), try desk.score("Kit"), try desk.record("Alpha", clicks: 4),
            try desk.record("Alpha no drums", clicks: 5), try desk.record("Alpha Drums", clicks: 6)
        ])
        let files: SongFiles = try #require(song.drafts.first).files
        let band: [URL?] = [files.audio, nil]
        #expect(files.audio?.lastPathComponent == "Alpha no drums.wav")

        await song.choose(nil, as: .drums, for: try #require(song.drafts.first))
        #expect(song.drafts.map(\.files.midi) == [files.midi])
        #expect(song.drafts.map(\.files.audio) + song.drafts.map(\.files.drums) == band)

        await song.add(try desk.score("New"), as: .score, for: nil)
        #expect(song.drafts.map(\.files.midi.lastPathComponent) == ["New.mid"])
        #expect(song.drafts.map(\.files.audio) + song.drafts.map(\.files.drums) == band)
    }
}
