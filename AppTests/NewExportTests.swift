import Foundation
import PracticeCore
import Testing

@testable import ShedLight

/// Checks that a new export of the whole song keeps what the drummer did in it at its place.
@Suite("New export of a song")
struct NewExportTests {
    /// The number of bars of the recording before the strokes, and the number of beats in them.
    private static let emptyBars: Int = 4
    private static let emptyBeats: Double = 16
    /// How much later than on a beat the strokes come, in seconds.
    private static let delay: Double = 0.11

    /// The files of the test.
    private let folder: WorkFolder
    /// The library with the song.
    private let shelf: SongShelf
    /// The song: 8 bars at 120 beats per minute, whose recording starts 4 bars before the strokes.
    private let song: LibrarySong.ID

    /// Prepares a library with one song.
    init() async throws {
        folder = try WorkFolder()
        shelf = try SongShelf(store: FileStore(folder: folder.url.appending(path: "Store")))
        let start: Double = Self.emptyBeats * MIDIFile.secondsPerBeat + Self.delay
        let files: URL = try folder.writeSong("Song", lateBy: start)
        let tray: ImportTray = folder.tray(for: shelf)
        await tray.add([files.appendingPathExtension("mid"), files.appendingPathExtension("wav")])
        let draft: ImportDraft = try #require(tray.ready.first)
        song = try #require(try shelf.add(draft, drumMap: tray.drumMap))
    }

    /// Opens the song and keeps what the drummer does in it.
    private func practise(_ action: (PracticeCore.Song) -> PracticeAction) async throws {
        let opened: SongShelf.OpenedSong = try await shelf.open(song)
        var session: PracticeSession = .init(song: opened.song, record: opened.record, settings: .standard)
        _ = session.handle(action(opened.song))
        try shelf.save(session, of: song)
    }

    /// Puts a new export of the song into a tray.
    private func export(lateBy delay: Double, secondsPerBeat: Double) async throws -> ImportTray {
        let files: URL = try folder.writeSong("Song", lateBy: delay, secondsPerBeat: secondsPerBeat)
        let tray: ImportTray = folder.tray(for: shelf)
        await tray.add([files.appendingPathExtension("mid"), files.appendingPathExtension("wav")])
        return tray
    }

    @Test(
        "[SR-887067/AK-d8np] keeps a section at its stroke in another tempo",
        arguments: [0.4, 0.6]
    )
    func keepsStrokeInOtherTempo(secondsPerBeat: Double) async throws {
        let bar: Int = Self.emptyBars + 2
        try await practise { song in .addSectionStart(song.practiceBars[bar].range.lowerBound, name: "Riff") }

        let tray: ImportTray = try await export(
            lateBy: Self.emptyBeats * secondsPerBeat + Self.delay,
            secondsPerBeat: secondsPerBeat
        )
        let draft: ImportDraft = try #require(tray.ready.first)
        _ = try shelf.add(draft, drumMap: tray.drumMap)

        let new: PracticeCore.Song = try await shelf.open(song).song
        #expect(new.notes.first?.position == new.practiceBars[Self.emptyBars].range.lowerBound)
        #expect(new.sections.first { section in section.name == "Riff" }?.bars.lowerBound == bar)
    }

    @Test("[SR-887067/AK-dm5b] keeps the title, the section and the recording if only new notes come")
    func takesNotesAlone() async throws {
        let bar: Int = Self.emptyBars + 2
        try await practise { song in .addSectionStart(song.practiceBars[bar].range.lowerBound, name: "Riff") }
        try shelf.change { library in library.rename(song: song, to: "Ember") }
        let old: SongShelf.OpenedSong = try await shelf.open(song)
        let recording: Recording = try await shelf.recordings(of: song).band
        let snare: UInt8 = 38
        let score: [UInt8] = MIDIFile.bytes(
            bars: 8, keys: [snare], rests: WorkFolder.rests, secondsPerBeat: MIDIFile.secondsPerBeat
        )
        let tray: ImportTray = folder.tray(for: shelf)
        await tray.add([try folder.write(score, to: "New/Song.mid")])
        let draft: ImportDraft = try #require(tray.ready.first)
        #expect(draft.replaced?.title == "Ember")

        #expect(try shelf.add(draft, drumMap: tray.drumMap) == song)

        let new: SongShelf.OpenedSong = try await shelf.open(song)
        #expect(shelf.library.songs.map(\.title) == ["Ember"])
        #expect(old.song.score.notes.first?.instrument == .kick)
        #expect(new.song.score.notes.first?.instrument == .snare)
        #expect(new.song.sections.contains { section in section.name == "Riff" })
        #expect(new.record == old.record)
        #expect(try await shelf.recordings(of: song).band.left == recording.left)
    }

    @Test("[SR-887067/AK-wqwt] keeps a shift of the strokes that the drummer makes while the new files wait")
    func keepsShift() async throws {
        let tray: ImportTray = try await export(
            lateBy: Self.emptyBeats * MIDIFile.secondsPerBeat + Self.delay * 2,
            secondsPerBeat: MIDIFile.secondsPerBeat
        )
        let draft: ImportDraft = try #require(tray.ready.first)
        let measured: SongPlacement = try #require(draft.reading).song.placement
        try await practise { _ in .moveStrokes(.milliseconds(40)) }

        _ = try shelf.add(draft, drumMap: tray.drumMap)

        let new: SongPlacement = try shelf.record(of: song).placement
        #expect(measured.source == .measured)
        #expect(new.source == .byHand)
        #expect(abs(new.audioOffset - measured.audioOffset - 0.04) < 0.001)
    }
}
