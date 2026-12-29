import Foundation
import PracticeCore
import SongFolder
import Testing

@testable import ShedLight

/// Checks how the app finds out what the recordings of a song hold, and how the drummer chooses it.
@Suite("Parts of recordings")
struct RecordingPartTests {
    /// The files of a test.
    private let folder: WorkFolder
    /// The files of a song.
    private let files: PartFiles
    /// The new songs.
    private let tray: ImportTray

    /// The names of the recordings of the only song: the song and its drums.
    private var parts: [String?] {
        get throws {
            let draft: ImportDraft = try #require(tray.drafts.first)
            #expect(tray.drafts.count == 1)
            return [draft.files.audio, draft.files.drums].map(\.?.lastPathComponent)
        }
    }

    /// Prepares the files and an empty library.
    init() throws {
        folder = try .init()
        files = try folder.writeParts()
        let library: URL = folder.url.appending(path: "Library")
        tray = folder.tray(for: try SongShelf(store: FileStore(folder: library)))
    }

    /// Returns the song with these notes.
    private func song(with score: URL) throws -> ImportDraft {
        try #require(
            tray.drafts.first { draft in draft.files.midi.lastPathComponent == score.lastPathComponent }
        )
    }

    /// Lets the drummer choose a recording of the only song for a part.
    private func choose(_ name: String?, as part: RecordingPart) async throws {
        let draft: ImportDraft = try #require(tray.drafts.first)
        let file: ImportFile? = tray.recordings(for: draft).first { file in file.name == name }
        await tray.choose(file, as: part, for: draft)
    }

    @Test("[SR-175d1b/AK-k9ty] hears which recording holds only the drums")
    func hearsDrums() async throws {
        await tray.add([files.drums, files.band, files.score])

        #expect(try parts == ["Two.wav", "One.wav"])
        #expect(tray.drafts.first?.hasDrumsTwice == false)
    }

    @Test("[SR-175d1b/AK-k9ty] hears the drums of a song in the library, also after they came alone")
    func hearsDrumsForLibrary() async throws {
        let shelf: SongShelf = try .init(store: FileStore(folder: folder.url.appending(path: "Other")))
        let old: ImportTray = folder.tray(for: shelf)
        await old.add([files.score])
        _ = try shelf.add(try #require(old.ready.first), drumMap: old.drumMap)
        let song: ImportTray = folder.tray(for: shelf, replacing: shelf.library.songs.first?.id)
        await song.add([files.drums])

        for new: [URL] in [[files.drums, files.band], [files.drums]] {
            await song.add(new)

            let recordings: [URL] = try #require(song.drafts.first).files.recordings
            #expect(recordings.map(\.lastPathComponent) == ["Two.wav", "One.wav"])
        }
    }

    @Test("[SR-175d1b/AK-r3sm] [SR-175d1b/AK-bt2x] says that the song has its drums in it, too")
    func findsDrumsInSong() async throws {
        // [SR-175d1b/AK-sy0s]
        await tray.add([files.drums, files.mix, files.score])
        #expect(try parts == ["Three.wav", "One.wav"])
        #expect(tray.drafts.first?.hasDrumsTwice == true)

        await tray.add([files.band])
        #expect(try parts == ["Two.wav", "One.wav"])
        #expect(tray.drafts.first?.hasDrumsTwice == false)
        #expect(tray.leftovers.map(\.name) == ["Three"])
    }

    @Test("[SR-97ab35/AK-rrd4] lets the drummer choose what each recording is")
    func followsDrummer() async throws {
        await tray.add([files.drums, files.band, files.mix, files.score])
        #expect(try parts == ["Two.wav", "One.wav"])

        try await choose("Three", as: .band)
        #expect(try parts == ["Three.wav", "One.wav"])
        try await choose(nil, as: .drums)
        #expect(try parts == ["Three.wav", nil])
        try await choose("Three", as: .drums)
        #expect(try parts == [nil, "Three.wav"])
        try await choose("Two", as: .band)
        #expect(try parts == ["Two.wav", "Three.wav"])
        try await choose("Three", as: .band)
        #expect(try parts == ["Three.wav", "Two.wav"])
        #expect(tray.leftovers.map(\.name) == ["One"])
        #expect(tray.leftovers.allSatisfy { file in tray.advice(for: file).contains("not used") })
    }

    @Test("[SR-97ab35/AK-gz7s] keeps the choice when new versions of the files come")
    func keepsChoice() async throws {
        let other: URL = try folder.write(MIDIFile.bytes(bars: 2, keys: []), to: "Other.mid")
        await tray.add([files.score, other])
        await tray.add(files.mix, as: .drums, for: try song(with: files.score))
        await tray.add(files.drums, as: .band, for: try song(with: files.score))

        await tray.add([files.score, files.mix, files.drums])
        await tray.add([files.drums])

        let recordings: [URL] = try song(with: files.score).files.recordings
        #expect(recordings.map(\.lastPathComponent) == ["One.wav", "Three.wav"])
        #expect(try song(with: other).files.recordings.isEmpty)
        #expect(tray.leftovers.isEmpty)
    }

    @Test("[SR-97ab35/AK-rs7b] adds a recording to one of several songs, whatever its name is")
    func addsToSong() async throws {
        let other: URL = try folder.write(MIDIFile.bytes(bars: 2, keys: []), to: "Other.mid")
        await tray.add([files.score, other])

        await tray.add(files.mix, as: .band, for: try song(with: files.score))
        await tray.add(files.drums, as: .drums, for: try song(with: files.score))
        await tray.add(files.band, as: .band, for: try song(with: other))
        #expect(try song(with: files.score).files.audio?.lastPathComponent == "Three.wav")
        #expect(try song(with: other).files.audio?.lastPathComponent == "Two.wav")
        #expect(tray.leftovers.isEmpty)

        // A recording belongs to one song only.
        await tray.add(files.band, as: .band, for: try song(with: files.score))
        let recordings: [URL] = try song(with: files.score).files.recordings
        #expect(recordings.map(\.lastPathComponent) == ["Two.wav", "One.wav"])
        #expect(try song(with: other).files.recordings.isEmpty)
        #expect(tray.leftovers.map(\.name) == ["Three"])
    }

    @Test("[SR-97ab35/AK-rs7b] adds a recording with the name of the other one to a song of an album")
    func addsSameName() async throws {
        let album: URL = folder.url.appending(path: "Album", directoryHint: .isDirectory)
        try folder.write(Array(Data(contentsOf: files.score)), to: "Album/Song.mid")
        try folder.write(Array(Data(contentsOf: files.band)), to: "Album/Song.wav")
        let drums: URL = try folder.write(Array(Data(contentsOf: files.drums)), to: "Drums/Song.wav")
        await tray.add([album])

        await tray.add(drums, as: .drums, for: tray.drafts.first)

        #expect(try parts == ["Song.wav", "Song.wav"])
        #expect(tray.drafts.first?.album == "Album")
        #expect(tray.drafts.first?.hasDrumsTwice == false)
        #expect(tray.leftovers.isEmpty)
    }

    @Test("[SR-97ab35/AK-d5n9] keeps the recordings and the title of a song that gets other notes")
    func changesNotes() async throws {
        let key: UInt8 = 99
        await tray.add([files.drums, files.band, files.score])
        tray.drafts.first?.title = "Ember"

        let score: URL = try folder.write(MIDIFile.bytes(bars: 8, keys: [key]), to: "New.mid")
        await tray.add(score, as: .score, for: tray.drafts.first)

        #expect(try parts == ["Two.wav", "One.wav"])
        #expect(tray.drafts.first?.title == "Ember")
        #expect(tray.unknownKeys == [key: 1])
    }

    @Test("[SR-97ab35/AK-qb0q] tells what each file of a waiting song is for")
    func tellsUse() async throws {
        await tray.add([files.score])
        let empty: ImportDraft = try #require(tray.drafts.first)
        #expect(SongPart.inOrder.map(empty.use) == ["Song", "Drums", "Notes"])
        #expect(SongPart.inOrder.map(empty.fileName) == [nil, nil, "Score.mid"])

        await tray.add([files.mix, files.drums])
        let loud: ImportDraft = try #require(tray.drafts.first)
        #expect(SongPart.inOrder.map(loud.use) == ["Song with drums", "Drums", "Notes"])

        await tray.add([files.band])
        let whole: ImportDraft = try #require(tray.drafts.first)
        #expect(SongPart.inOrder.map(whole.use) == ["Song without drums", "Drums", "Notes"])
        #expect(SongPart.inOrder.map(whole.fileName) == ["Two.wav", "One.wav", "Score.mid"])
    }
}
