import Foundation
import PracticeCore
import SongFolder
import Testing

@testable import ShedLight

/// Checks that a new version of a song comes in as a whole or not at all, whatever goes wrong.
@Suite("New version that does not come in or open")
struct UnsavedVersionTests {
    /// The number of the bar in which the section of the drummer starts.
    private static let sectionBar: Int = 5
    /// How much later than the strokes the recording of the song has its clicks, in seconds.
    private static let delay: Double = 4.11

    /// The files of the test.
    private let folder: WorkFolder
    /// Keeps the songs.
    private let store: FileStore
    /// The library with the song.
    private let shelf: SongShelf
    /// The song, whose recording starts two bars and a bit before the strokes.
    private let song: LibrarySong.ID
    /// The practice of the drummer, who has added a section and still has the song open.
    private let session: PracticeSession

    /// Prepares a library with one song.
    init() async throws {
        folder = try WorkFolder()
        store = FileStore(folder: folder.url.appending(path: "Store"))
        shelf = try SongShelf(store: store)
        let files: URL = try folder.writeSong("Song", lateBy: Self.delay)
        let tray: ImportTray = folder.tray(for: shelf)
        await tray.add([files.appendingPathExtension("mid"), files.appendingPathExtension("wav")])
        let draft: ImportDraft = try #require(tray.ready.first)
        song = try #require(try shelf.add(draft, drumMap: tray.drumMap))
        let opened: SongShelf.OpenedSong = try await shelf.open(song)
        var practice: PracticeSession = .init(song: opened.song, record: opened.record, settings: .standard)
        let bar: PracticeBar = opened.song.practiceBars[Self.sectionBar - 1]
        _ = practice.handle(.addSectionStart(bar.range.lowerBound, name: "Riff"))
        try shelf.save(practice, of: song)
        session = practice
    }

    /// Puts a new version into a tray, whose MIDI file starts one bar earlier in the same music.
    ///
    /// Its recording has the clicks at the same time as before or at another one.
    private func newVersion(lateBy delay: Double = Self.delay) async throws -> (ImportDraft, ImportTray) {
        let beats: Int = 4
        let rests: [Int] = Array(0..<beats) + WorkFolder.rests.map { beat in beat + beats }
        let score: [UInt8] = MIDIFile.bytes(
            bars: 9, keys: [], rests: Set(rests), secondsPerBeat: MIDIFile.secondsPerBeat
        )
        let recording: URL = try folder.writeSong("Song", lateBy: delay).appendingPathExtension("wav")
        let tray: ImportTray = folder.tray(for: shelf)
        await tray.add([try folder.write(score, to: "Song.mid"), recording])
        return (try #require(tray.ready.first), tray)
    }

    /// Returns the number of the bar in which the section of the drummer starts now.
    private func sectionBar() async throws -> Int? {
        let opened: PracticeCore.Song = try await shelf.open(song).song
        let start: PracticeCore.Position? = opened.sections.first { section in section.name == "Riff" }?
            .range.lowerBound
        return opened.practiceBars.first { bar in bar.range.lowerBound == start }?.number
    }

    @Test("[SR-887067/AK-sy98] keeps the song as it was if one of the new files cannot come in")
    func keepsOldVersion() async throws {
        let old: Data = try .init(contentsOf: try store.files(of: song).midi)
        let (draft, tray): (ImportDraft, ImportTray) = try await newVersion()
        try FileManager.default.removeItem(at: try #require(draft.files.audio))

        #expect(throws: (any Error).self) { try shelf.add(draft, drumMap: tray.drumMap) }

        #expect(try Data(contentsOf: store.files(of: song).midi) == old)
        #expect(try shelf.record(of: song) == session.record)
        let songs: String = folder.url.appending(path: "Store/songs").path(percentEncoded: false)
        #expect(try FileManager.default.contentsOfDirectory(atPath: songs) == [song.uuidString])

        let (again, next): (ImportDraft, ImportTray) = try await newVersion()
        _ = try shelf.add(again, drumMap: next.drumMap)
        #expect(try await shelf.open(song).song.practiceBars.count == 10)
        #expect(try await sectionBar() == Self.sectionBar)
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

        let old: Data = try .init(contentsOf: try #require(try store.files(of: song).audio))
        let changes: String = "Store/songs/\(song.uuidString)/record.json"
        try FileManager.default.removeItem(at: folder.url.appending(path: changes))
        // A folder in the place of the changes lets no new version be saved.
        try folder.write([1], to: "\(changes)/file")
        #expect(throws: (any Error).self) { try store.take(new, with: session.record, for: song) }
        #expect(try Data(contentsOf: try #require(try store.files(of: song).audio)) == old)
        try FileManager.default.removeItem(at: folder.url.appending(path: changes))

        try store.take(new, with: session.record, for: song)

        let kept: SongFiles = try store.files(of: song)
        #expect(try Data(contentsOf: kept.midi) == Data(contentsOf: new.midi))
        #expect(try Data(contentsOf: try #require(kept.audio)) == Data(contentsOf: try #require(new.audio)))
    }

    @Test("[SR-887067/AK-sy98] takes the open song along if only the list of the songs cannot be saved")
    func followsNewVersion() async throws {
        let (draft, tray): (ImportDraft, ImportTray) = try await newVersion()
        let list: URL = folder.url.appending(path: "Store/library.json")
        try FileManager.default.removeItem(at: list)
        // A folder in the place of the list lets no list be saved.
        try folder.write([1], to: "Store/library.json/file")
        #expect(throws: (any Error).self) { try shelf.add(draft, drumMap: tray.drumMap) }
        try FileManager.default.removeItem(at: list)

        // The song before is still on the screen, and the drummer does something in it.
        try shelf.save(session, of: song)

        #expect(try shelf.record(of: song).placement == draft.reading?.song.placement)
        #expect(try await sectionBar() == Self.sectionBar)
        let (again, next): (ImportDraft, ImportTray) = try await newVersion()
        _ = try shelf.add(again, drumMap: next.drumMap)
        #expect(try await sectionBar() == Self.sectionBar)
    }

    @Test("[SR-887067/AK-sy98] starts anew after the app ended while a new version got ready")
    func startsAnew() async throws {
        try folder.write([1], to: "Store/songs/\(song.uuidString).next/band.mp3")
        let (draft, tray): (ImportDraft, ImportTray) = try await newVersion()

        _ = try shelf.add(draft, drumMap: tray.drumMap)

        #expect(try store.files(of: song).audio?.lastPathComponent == "band.wav")
        #expect(try await sectionBar() == Self.sectionBar)
    }

    @Test(
        "[SR-887067/AK-sy98] takes the open song along if the new version does not open",
        arguments: [true, false]
    )
    func followsUnopenedVersion(isDamaged: Bool) async throws {
        let (draft, tray): (ImportDraft, ImportTray) = try await newVersion()
        _ = try shelf.add(draft, drumMap: tray.drumMap)
        if isDamaged {
            let score: URL = try store.files(of: song).midi
            let content: Data = try .init(contentsOf: score)
            try Data([1]).write(to: score)
            await #expect(throws: (any Error).self) { try await shelf.open(song) }
            try content.write(to: score)
        } else {
            // The drummer has asked for another song in the meantime.
            shelf.leave(try await shelf.open(song), of: song)
        }

        // The song before is still on the screen, and the drummer does something in it.
        try shelf.save(session, of: song)

        #expect(try shelf.record(of: song).placement == draft.reading?.song.placement)
        #expect(try await sectionBar() == Self.sectionBar)
    }

    /// Keeps the main thread busy, so the app reads the files to the end and goes no step further.
    ///
    /// If a slow machine needs longer to read them, the tests that use it check less, but none of them fails.
    private func finishReading() { Thread.sleep(forTimeInterval: 0.3) }

    /// Opens the song while other files come in after the app has read the old ones.
    private func open(during change: () throws -> Void) async throws -> SongShelf.OpenedSong {
        let opening: Task<SongShelf.OpenedSong, any Error> = .immediate { try await shelf.open(song) }
        finishReading()
        try change()
        return try await opening.value
    }

    @Test("[SR-887067/AK-sy98] keeps the section at its bar if a new version comes in while the song opens")
    func followsVersionWhileOpening() async throws {
        let (draft, tray): (ImportDraft, ImportTray) = try await newVersion()

        let opened: SongShelf.OpenedSong = try await open {
            _ = try shelf.add(draft, drumMap: tray.drumMap)
        }
        try shelf.save(
            PracticeSession(song: opened.song, record: opened.record, settings: .standard), of: song
        )

        #expect(try await sectionBar() == Self.sectionBar)
    }

    @Test("[SR-887067/AK-z8rw] keeps the start of a recording that comes in while the app hears the old one")
    func keepsStartOfNewRecording() async throws {
        // An older version of the app has measured nothing.
        try store.save(.new, of: song)
        let (draft, tray): (ImportDraft, ImportTray) = try await newVersion(lateBy: Self.delay + 1)
        let placement: SongPlacement = try #require(draft.reading).song.placement
        #expect(placement.source == .measured)

        _ = try await open { _ = try shelf.add(draft, drumMap: tray.drumMap) }

        #expect(try shelf.record(of: song).placement == placement)
    }

    @Test("[SR-887067/AK-wqwt] keeps moved strokes after the files changed while the new version opened")
    func keepsMovedStrokes() async throws {
        let (draft, tray): (ImportDraft, ImportTray) = try await newVersion()
        _ = try shelf.add(draft, drumMap: tray.drumMap)
        let opening: Task<SongShelf.OpenedSong, any Error> = .immediate { try await shelf.open(song) }
        // While the app reads the notes, the song loses the recording of its drums.
        try shelf.removeDrumRecording(of: song)
        let opened: SongShelf.OpenedSong = try await opening.value

        var practice: PracticeSession = .init(song: opened.song, record: opened.record, settings: .standard)
        _ = practice.handle(.moveStrokes(.beats(1)))
        try shelf.save(practice, of: song)

        #expect(try shelf.record(of: song).placement == practice.song.placement)
        #expect(practice.song.placement != opened.song.placement)
    }
}
