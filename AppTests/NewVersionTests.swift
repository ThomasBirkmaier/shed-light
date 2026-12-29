import Foundation
import PracticeCore
import SongFolder
import Testing

@testable import ShedLight

/// Checks how new files take the place of those of a song.
@Suite("New version of a song")
struct NewVersionTests {
    /// The files of the test.
    private let folder: WorkFolder
    /// Keeps the songs.
    private let store: FileStore
    /// The library with the song.
    private let shelf: SongShelf
    /// The song: 8 bars, a recording that starts late, and a section that the drummer added.
    private let song: LibrarySong.ID
    /// What the drummer did in the song before.
    private let record: SongRecord

    /// Prepares a library with one song.
    init() async throws {
        folder = try WorkFolder()
        store = FileStore(folder: folder.url.appending(path: "Store"))
        shelf = try SongShelf(store: store)
        let files: URL = try folder.writeSong("Song", lateBy: 0.11)
        let tray: ImportTray = folder.tray(for: shelf)
        await tray.add([files.appendingPathExtension("mid"), files.appendingPathExtension("wav")])
        let draft: ImportDraft = try #require(tray.ready.first)
        song = try #require(try shelf.add(draft, drumMap: tray.drumMap))
        let opened: SongShelf.OpenedSong = try await shelf.open(song)
        var session: PracticeSession = .init(song: opened.song, record: opened.record, settings: .standard)
        _ = session.handle(.addSectionStart(opened.song.practiceBars[2].range.lowerBound, name: "Break"))
        _ = session.handle(.stepTempo(-1))
        try shelf.save(session, of: song)
        record = session.record
    }

    /// Lets files take the place of those of the song, as the drummer does at the song itself.
    private func replace(with files: [URL]) async throws -> SongShelf.OpenedSong {
        let tray: ImportTray = folder.tray(for: shelf, replacing: song)
        await tray.add(files)
        #expect(tray.drafts.count == 1)
        let draft: ImportDraft = try #require(tray.ready.first)
        #expect(try shelf.add(draft, drumMap: tray.drumMap) == song)
        #expect(shelf.library.songs.map(\.title) == ["Song"])
        return try await shelf.open(song)
    }

    @Test("[SR-fec05e/AK-hr8f] replaces the MIDI file alone by one with another name")
    func replacesScore() async throws {
        let recording: Recording = try await shelf.recordings(of: song).band

        let again: SongShelf.OpenedSong = try await replace(
            with: [try folder.write(MIDIFile.bytes(bars: 12, keys: []), to: "Drums final.mid")]
        )

        #expect(again.song.score.notes.count == 12 * 4)
        #expect(try await shelf.recordings(of: song).band.left == recording.left)
        #expect(again.record.edits == record.edits)
        #expect(again.record.tempoRatio == record.tempoRatio)
    }

    @Test("[SR-fec05e/AK-c054] replaces the audio file alone by another one and measures its start again")
    func replacesRecording() async throws {
        let before: SongShelf.OpenedSong = try await shelf.open(song)
        let recording: Recording = try await shelf.recordings(of: song).band
        let delay: Double = 0.05
        let files: URL = try folder.writeSong("Band final", lateBy: delay)

        let again: SongShelf.OpenedSong = try await replace(with: [files.appendingPathExtension("wav")])

        #expect(again.song.score.notes == before.song.score.notes)
        #expect(try await shelf.recordings(of: song).band.left != recording.left)
        #expect(abs(again.record.placement.audioOffset - delay) < 0.005)
        #expect(again.record.edits == record.edits)
    }

    @Test("[SR-fec05e/AK-hsy2] takes the last file of each kind for the song")
    func takesLastFile() async throws {
        let tray: ImportTray = folder.tray(for: shelf, replacing: song)
        await tray.add([try folder.write(MIDIFile.bytes(bars: 2, keys: []), to: "First.mid")])
        await tray.add([try folder.write(MIDIFile.bytes(bars: 4, keys: []), to: "Second.mid")])

        #expect(tray.drafts.map(\.files.midi.lastPathComponent) == ["Second.mid"])
        #expect(tray.leftovers.isEmpty)
    }

    @Test("[SR-6c4176/AK-vg2w] keeps the recording of a song if the new one holds no sound")
    func refusesEmptyRecording() async throws {
        let tray: ImportTray = folder.tray(for: shelf)
        // One byte is only half a sample.
        await tray.add([try folder.write(WAVFile.bytes(of: []) + [0], to: "New/Song.wav")])

        guard case .failed(let reason) = try #require(tray.drafts.first).state else {
            Issue.record("The app took a recording without sound.")
            return
        }
        #expect(!reason.isEmpty)
        #expect(tray.ready.isEmpty)
    }

    @Test("[SR-887067/AK-qjr4] finds the song of an audio file that comes alone")
    func findsSongOfRecording() async throws {
        let delay: Double = 0.05
        let tray: ImportTray = folder.tray(for: shelf)
        let files: URL = try folder.writeSong("New/Song", lateBy: delay)
        let other: URL = try folder.writeSong("New/Other", lateBy: delay)

        await tray.add([files.appendingPathExtension("wav"), other.appendingPathExtension("wav")])

        #expect(tray.leftovers.map(\.name) == ["Other"])
        let draft: ImportDraft = try #require(tray.ready.first)
        #expect(try shelf.add(draft, drumMap: tray.drumMap) == song)
        #expect(abs(try shelf.record(of: song).placement.audioOffset - delay) < 0.005)
    }

    @Test("[SR-fec05e/AK-pdyg] keeps the drum map of the song and adds a new key to it alone")
    func keepsDrumMap() async throws {
        let common: DrumMap = shelf.library.drumMap
        let own: DrumMap = .init(instruments: [36: .snare])
        try shelf.setDrumMap(own, of: song)
        let tray: ImportTray = folder.tray(for: shelf, replacing: song)

        await tray.add([try folder.write(MIDIFile.bytes(bars: 2, keys: [90, 90]), to: "Drums final.mid")])
        #expect(tray.unknownKeys == [90: 2])
        await tray.assign(.china, toKey: 90)
        #expect(tray.instrument(forKey: 90) == .china)
        let draft: ImportDraft = try #require(tray.ready.first)
        _ = try shelf.add(draft, drumMap: tray.drumMap)

        #expect(try shelf.record(of: song).drumMap == own.assigning(.china, toKey: 90))
        #expect(shelf.library.drumMap == common)
        #expect(try await shelf.open(song).song.score.notes.map(\.instrument).contains(.china))
    }

    /// Puts files among those of new songs, in the order in which they come.
    private func newSongs(_ files: [URL]) async -> ImportTray {
        let tray: ImportTray = folder.tray(for: shelf)
        for file: URL in files {
            await tray.add([file])
        }
        return tray
    }

    @Test("[SR-887067/AK-d2ns] gives a song of the library only one new version")
    func makesOneVersion() async throws {
        let files: URL = try folder.writeSong("New/Song", lateBy: 0.23)
        let recording: URL = files.appendingPathExtension("wav")
        let copy: URL = files.appendingPathExtension("aif")
        try FileManager.default.copyItem(at: recording, to: copy)

        let tray: ImportTray = folder.tray(for: shelf)
        await tray.add([files.appendingPathExtension("mid"), recording, copy])

        #expect(tray.drafts.map(\.replaced?.id) == [song])
        #expect(tray.leftovers.map(\.name) == ["Song"])
    }

    @Test("[SR-887067/AK-wykk] keeps the files of two songs of the library apart")
    func keepsSongsApart() async throws {
        let first: ImportTray = await newSongs([
            try folder.write(MIDIFile.bytes(bars: 4, keys: []), to: "Other.mid")
        ])
        let other: LibrarySong.ID = try #require(
            try shelf.add(first.drafts[0], drumMap: first.drumMap)
        )
        let recording: URL = try folder.writeSong("New/Song", lateBy: 0.23).appendingPathExtension("wav")
        let score: URL = try folder.write(MIDIFile.bytes(bars: 6, keys: []), to: "New/Other.mid")

        let tray: ImportTray = await newSongs([recording, score])

        #expect(tray.drafts.map(\.replaced?.id) == [song, other])
        #expect(tray.drafts.map(\.keepsScore) == [true, false])
    }

    @Test("[SR-887067/AK-rn4n] finds the song of a MIDI file whose new recording has another name")
    func findsSongOfScore() async throws {
        let files: URL = try folder.writeSong("New/Song", lateBy: 0.23)
        let recording: URL = folder.url.appending(path: "New/Band final.wav")
        try FileManager.default.moveItem(at: files.appendingPathExtension("wav"), to: recording)

        let tray: ImportTray = await newSongs([files.appendingPathExtension("mid"), recording])

        #expect(tray.drafts.map(\.replaced?.id) == [song])
        #expect(tray.drafts.first?.files.audio?.lastPathComponent == "Band final.wav")
    }

    @Test("[SR-fec05e/AK-vgk1] keeps the title and the drums that the drummer chose when another file comes")
    func keepsEntries() async throws {
        try shelf.setDrumMap(DrumMap(instruments: [36: .kick]), of: song)
        let tray: ImportTray = folder.tray(for: shelf, replacing: song)
        await tray.add([try folder.write(MIDIFile.bytes(bars: 8, keys: [90]), to: "Drums final.mid")])
        await tray.assign(.china, toKey: 90)
        try #require(tray.drafts.first).title = "Better"

        let recording: URL = try folder.writeSong("Band final", lateBy: 0.23).appendingPathExtension("wav")
        await tray.add([recording])

        let draft: ImportDraft = try #require(tray.ready.first)
        #expect(draft.title == "Better")
        #expect(draft.ownDrumMap?.instruments[90] == .china)
        #expect(tray.unknownKeys == [90: 1])
        await tray.remove(draft)
        #expect(tray.unknownKeys.isEmpty)
    }

    @Test("[SR-b3e2f5/AK-zvps] changes only the drum maps that did not know a key")
    func changesAskingMaps() async throws {
        let own: DrumMap = .init(instruments: [36: .kick, 90: .ride])
        try shelf.setDrumMap(own, of: song)
        let keys: [UInt8] = [90]
        let tray: ImportTray = await newSongs([
            try folder.write(MIDIFile.bytes(bars: 2, keys: keys), to: "New/Song.mid"),
            try folder.write(MIDIFile.bytes(bars: 2, keys: keys), to: "New/Another.mid")
        ])

        #expect(tray.unknownKeys == [90: 1])
        await tray.assign(.china, toKey: 90)

        #expect(tray.drumMap.instruments[90] == .china)
        #expect(tray.drafts.compactMap(\.ownDrumMap) == [own])
    }

    @Test("[SR-887067/AK-qxk8] can take the same files again after a failure")
    func takesFilesAgain() throws {
        let files: URL = try folder.writeSong("New/Song", lateBy: 0.23)
        let new: SongFiles = .init(
            name: "Song",
            album: nil,
            midi: files.appendingPathExtension("mid"),
            audio: files.appendingPathExtension("wav"),
            drums: nil
        )

        try store.take(new, with: record, for: song)
        try store.take(new, with: record, for: song)

        let kept: SongFiles = try store.files(of: song)
        #expect(try Data(contentsOf: kept.midi) == Data(contentsOf: new.midi))
        #expect(try Data(contentsOf: try #require(kept.audio)) == Data(contentsOf: try #require(new.audio)))
    }

    @Test("[SR-e7dd97/AK-hzzh] [SR-e7dd97/AK-fqf6] takes the drums alone for a song and removes them again")
    func takesDrums() async throws {
        let before: Recording = try await shelf.recordings(of: song).band
        let drums: URL = try folder.writeSong("Song Drums", lateBy: 0.11).appendingPathExtension("wav")

        let again: SongShelf.OpenedSong = try await replace(with: [drums])

        #expect(shelf.hasDrumRecording(song))
        let recordings: SongRecordings = try await shelf.recordings(of: song)
        #expect(recordings.band.left == before.left)
        #expect(recordings.drums.left == before.left)
        #expect(again.record.edits == record.edits)
        try shelf.removeDrumRecording(of: song)
        #expect(!shelf.hasDrumRecording(song))
        #expect(try await shelf.recordings(of: song).drums.left.isEmpty)
    }

    @Test("[SR-e7dd97/AK-qt61] takes the song without its drums and the drums that come without a MIDI file")
    func takesBothRecordings() async throws {
        let first: URL = try folder.writeSong("New/Song", lateBy: 0.23).appendingPathExtension("wav")
        let second: URL = try folder.writeSong("New/Song Drums", lateBy: 0.23).appendingPathExtension("wav")

        let tray: ImportTray = folder.tray(for: shelf)
        await tray.add([first, second])

        let draft: ImportDraft = try #require(tray.drafts.first)
        #expect(tray.drafts.count == 1)
        #expect(tray.leftovers.isEmpty)
        #expect(draft.files.audio?.lastPathComponent == first.lastPathComponent)
        #expect(draft.files.drums?.lastPathComponent == second.lastPathComponent)
        #expect(draft.replaced?.id == song)
    }

    @Test("[SR-e7dd97/AK-p8y1] takes a recording without drums in place of the whole song that came first")
    func takesBetterRecording() async throws {
        let whole: URL = try folder.writeSong("Whole/Song", lateBy: 0)
        let band: URL = try folder.writeSong("Band/Song no drums", lateBy: 0)
        let tray: ImportTray = folder.tray(for: shelf, replacing: song)
        await tray.add([whole.appendingPathExtension("wav")])
        await tray.add([band.appendingPathExtension("wav")])

        let files: SongFiles = try #require(tray.drafts.first?.files)
        #expect(files.audio?.lastPathComponent == "Song no drums.wav")
        #expect(files.drums == nil)
    }

    @Test("[SR-e7dd97/AK-bqxg] takes the band and the drums in place of the whole song at once")
    func sortsBothRecordings() async throws {
        let names: [String] = ["Song (short w:o Click w:o Drums)", "Song (short Drums)"]
        let files: [URL] = try names.map { name in
            try folder.writeSong(name, lateBy: 0).appendingPathExtension("wav")
        }
        let tray: ImportTray = folder.tray(for: shelf, replacing: song)

        await tray.add(files)

        let new: SongFiles = try #require(tray.drafts.first?.files)
        #expect([new.audio, new.drums].map(\.?.lastPathComponent) == names.map { name in "\(name).wav" })
    }

    @Test("[SR-e7dd97/AK-yb2x] lets the two recordings change their places")
    func swapsRecordings() async throws {
        let first: URL = try folder.writeSong("Rest", lateBy: 0.23).appendingPathExtension("wav")
        let second: URL = try folder.writeSong("Beat", lateBy: 0.23).appendingPathExtension("wav")
        let tray: ImportTray = folder.tray(for: shelf, replacing: song)
        await tray.add([second, first])
        let draft: ImportDraft = try #require(tray.drafts.first)
        let names: [String?] = [draft.files.audio, draft.files.drums].map(\.?.lastPathComponent)
        #expect(Set(names) == ["Rest.wav", "Beat.wav"])

        let drums: ImportFile? = tray.recordings(for: draft).first { file in file.url == draft.files.drums }
        await tray.choose(drums, as: .band, for: draft)

        let swapped: ImportDraft = try #require(tray.drafts.first)
        #expect([swapped.files.drums, swapped.files.audio].map(\.?.lastPathComponent) == names)
    }
}
