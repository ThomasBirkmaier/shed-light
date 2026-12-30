import Foundation
import PracticeCore
import SongFolder
import Testing

@testable import ShedLight

/// Checks how the app keeps the songs of the drummer.
@Suite("Song shelf")
struct SongShelfTests {
    /// The files of the test.
    private let folder: WorkFolder
    /// Keeps the songs.
    private let store: FileStore

    /// Prepares an empty library.
    init() throws {
        folder = try WorkFolder()
        store = FileStore(folder: folder.url.appending(path: "Store"))
    }

    @Test("[SR-be3d20/AK-kqnt] opens a song with what the drummer changed in it after a new start")
    func keepsSong() async throws {
        let first: SongShelf = try .init(store: store)
        let id: LibrarySong.ID = try await folder.importSong(keys: [], into: first)
        let opened: SongShelf.OpenedSong = try await first.open(id)
        var session: PracticeSession = .init(song: opened.song, record: opened.record, settings: .standard)
        let start: PracticeCore.Position = opened.song.practiceBars[2].range.lowerBound
        _ = session.handle(.addSectionStart(start, name: "Riff"))
        try first.save(session, of: id)

        let second: SongShelf = try .init(store: store)
        let again: SongShelf.OpenedSong = try await second.open(id)

        #expect(second.library.song(id)?.title == "Song")
        #expect(again.record == session.record)
        #expect(again.song.sections.contains { section in section.range.lowerBound == start })
    }

    /// Puts files into a new tray and returns the first song.
    private func draft(_ files: [URL], for shelf: SongShelf) async throws -> (ImportDraft, ImportTray) {
        let tray: ImportTray = folder.tray(for: shelf)
        await tray.add(files)
        return (try #require(tray.ready.first), tray)
    }

    @Test(
        "[SR-887067/AK-dm5b] keeps the changes of the drummer and the recording after a new export of the drums"
    )
    func keepsChanges() async throws {
        let shelf: SongShelf = try .init(store: store)
        let song: URL = try folder.writeSong("Song", lateBy: 0.11)
        let (first, tray): (ImportDraft, ImportTray) = try await draft(
            [song.appendingPathExtension("mid"), song.appendingPathExtension("wav")],
            for: shelf
        )
        let id: LibrarySong.ID = try #require(try shelf.add(first, drumMap: tray.drumMap))
        let opened: SongShelf.OpenedSong = try await shelf.open(id)
        var session: PracticeSession = .init(song: opened.song, record: opened.record, settings: .standard)
        _ = session.handle(.addSectionStart(opened.song.practiceBars[2].range.lowerBound, name: "Riff"))
        try shelf.save(session, of: id)

        let (second, nextTray): (ImportDraft, ImportTray) = try await draft(
            [song.appendingPathExtension("mid")],
            for: shelf
        )
        #expect(second.earlier?.title == "Song")
        #expect(try shelf.add(second, drumMap: nextTray.drumMap) == id)

        let again: SongShelf.OpenedSong = try await shelf.open(id)
        #expect(shelf.library.songs.count == 1)
        #expect(again.record == session.record)
        #expect(again.files.audio != nil)
    }

    /// Takes a song with its recording into a library and adds a section start in bar 5.
    private func addSong(_ files: URL, to shelf: SongShelf) async throws -> LibrarySong.ID {
        let (draft, tray): (ImportDraft, ImportTray) = try await draft(
            [files.appendingPathExtension("mid"), files.appendingPathExtension("wav")],
            for: shelf
        )
        let id: LibrarySong.ID = try #require(try shelf.add(draft, drumMap: tray.drumMap))
        let opened: SongShelf.OpenedSong = try await shelf.open(id)
        var session: PracticeSession = .init(song: opened.song, record: opened.record, settings: .standard)
        _ = session.handle(.addSectionStart(opened.song.practiceBars[4].range.lowerBound, name: "Riff"))
        try shelf.save(session, of: id)
        return id
    }

    /// Returns the number of the bar in which the section that the drummer added starts.
    private func sectionBar(in id: LibrarySong.ID, of shelf: SongShelf) async throws -> Int? {
        let song: PracticeCore.Song = try await shelf.open(id).song
        let section: Section? = song.sections.first { section in section.name == "Riff" }
        return song.practiceBars.first { bar in bar.range.lowerBound == section?.range.lowerBound }?.number
    }

    @Test("[SR-887067/AK-rkdr] keeps a section at its stroke in a recording with more bars")
    func keepsStrokeOfSection() async throws {
        let shelf: SongShelf = try .init(store: store)
        let id: LibrarySong.ID = try await addSong(try folder.writeSong("Song", lateBy: 0.11), to: shelf)
        #expect(try await sectionBar(in: id, of: shelf) == 5)

        let song: URL = try folder.writeSong("Song", lateBy: 4.11)
        let (second, tray): (ImportDraft, ImportTray) = try await draft(
            [song.appendingPathExtension("mid"), song.appendingPathExtension("wav")],
            for: shelf
        )
        _ = try shelf.add(second, drumMap: tray.drumMap)

        #expect(try await sectionBar(in: id, of: shelf) == 7)
    }

    @Test("[SR-887067/AK-jzpm] keeps a section at its bar when a new MIDI file starts earlier")
    func keepsBarOfSection() async throws {
        let shelf: SongShelf = try .init(store: store)
        let id: LibrarySong.ID = try await addSong(try folder.writeSong("Song", lateBy: 4.11), to: shelf)
        #expect(try await sectionBar(in: id, of: shelf) == 5)

        let beats: Int = 4
        let rests: [Int] = Array(0..<beats) + WorkFolder.rests.map { beat in beat + beats }
        let midi: URL = try folder.write(
            MIDIFile.bytes(
                bars: 9, keys: [], rests: Set(rests), secondsPerBeat: MIDIFile.secondsPerBeat
            ),
            to: "Song.mid"
        )
        let (second, tray): (ImportDraft, ImportTray) = try await draft([midi], for: shelf)
        _ = try shelf.add(second, drumMap: tray.drumMap)

        #expect(try await shelf.open(id).song.practiceBars.count == 10)
        #expect(try await sectionBar(in: id, of: shelf) == 5)
    }

    @Test("[SR-7c8327/AK-d7n4] gives a song of an older version of the app its empty bars")
    func placesOldSong() async throws {
        let shelf: SongShelf = try .init(store: store)
        let id: LibrarySong.ID = try await addSong(try folder.writeSong("Song", lateBy: 4.11), to: shelf)
        let edits: String = #"{"addedMarkers": [], "removedMarkers": [], "removedSpots": []}"#
        try folder.write(
            Array(#"{"version": 2, "audioOffset": 0.11, "edits": \#(edits)}"#.utf8),
            to: "Store/songs/\(id.uuidString)/record.json"
        )

        let opened: SongShelf.OpenedSong = try await shelf.open(id)

        #expect(opened.song.practiceBars.count == 10)
        #expect(opened.record.placement.source == .measured)
        #expect(try SongShelf(store: store).record(of: id) == opened.record)
    }

    @Test(
        "[SR-887067/AK-qfrw] makes a second song of files with the same name if the drummer wants so",
        arguments: [nil, "Album"]
    )
    func addsSecondSong(album: String?) async throws {
        let shelf: SongShelf = try .init(store: store)
        let id: LibrarySong.ID = try await folder.importSong(keys: [], into: shelf)
        try shelf.change { library in library.move(id, toAlbumNamed: album) }
        let (second, tray): (ImportDraft, ImportTray) = try await draft(
            [folder.url.appending(path: "Song.mid")],
            for: shelf
        )

        await tray.setReplacesEarlier(false, for: second)

        #expect(try shelf.add(second, drumMap: tray.drumMap) != id)
        #expect(shelf.library.songs.map(\.title) == ["Song", "Song 2"])
    }

    @Test("[SR-887067/AK-qfrw] gives a second song no title of the first one, unless the drummer entered it")
    func namesSecondSong() async throws {
        let shelf: SongShelf = try .init(store: store)
        let id: LibrarySong.ID = try await folder.importSong(keys: [], into: shelf)
        try shelf.change { library in library.rename(song: id, to: "Ember") }
        let (second, tray): (ImportDraft, ImportTray) = try await draft(
            [folder.url.appending(path: "Song.mid")],
            for: shelf
        )
        #expect(second.title == "Ember")

        await tray.setReplacesEarlier(false, for: second)
        #expect(second.title == "Song")
        await tray.setReplacesEarlier(true, for: second)
        #expect(second.title == "Ember")
        second.title = "Mine"
        await tray.setReplacesEarlier(false, for: second)
        _ = try shelf.add(second, drumMap: tray.drumMap)

        #expect(shelf.library.songs.map(\.title) == ["Ember", "Mine"])
    }

    @Test("[SR-887067/AK-fncj] finds the song again after it moved into an album")
    func findsMovedSong() async throws {
        let shelf: SongShelf = try .init(store: store)
        let id: LibrarySong.ID = try await folder.importSong(keys: [], into: shelf)
        try shelf.change { library in library.move(id, to: library.album(named: "Album"), at: 0) }

        let again: LibrarySong.ID = try await folder.importSong(keys: [], into: shelf)

        #expect(again == id)
        #expect(shelf.library.albums.map(\.songs) == [[id]])
    }

    @Test("[SR-34a996/AK-b981] opens a song after the original is gone")
    func keepsCopy() async throws {
        let shelf: SongShelf = try .init(store: store)
        let id: LibrarySong.ID = try await folder.importSong(keys: [], into: shelf)
        try FileManager.default.removeItem(at: folder.url.appending(path: "Song.mid"))

        #expect(try await shelf.open(id).song.practiceBars.count == 8)
    }

    @Test("[SR-be3d20/AK-wvhn] deletes the files of a song")
    func deletesSong() async throws {
        let shelf: SongShelf = try .init(store: store)
        let id: LibrarySong.ID = try await folder.importSong(keys: [], into: shelf)
        let file: String = try store.files(of: id).midi.path(percentEncoded: false)
        #expect(FileManager.default.fileExists(atPath: file))

        try shelf.remove(id)

        #expect(!FileManager.default.fileExists(atPath: file))
        #expect(try SongShelf(store: store).library.songs.isEmpty)
    }

    @Test("[SR-be3d20/AK-y7ps] does not replace a list that it cannot read")
    func keepsDamagedList() throws {
        let list: URL = try folder.write([1, 2, 3], to: "Store/library.json")

        #expect(throws: (any Error).self) { try SongShelf(store: store) }
        #expect(try Data(contentsOf: list) == Data([1, 2, 3]))
    }

    @Test("[SR-887067/AK-q880] keeps what the drummer changed at the song while new files were read")
    func keepsLaterChanges() async throws {
        let key: UInt8 = 60
        let shelf: SongShelf = try .init(store: store)
        let id: LibrarySong.ID = try await folder.importSong(keys: [key], into: shelf)
        let new: URL = try folder.write(MIDIFile.bytes(bars: 4, keys: [key]), to: "New/Song.mid")
        let (draft, tray): (ImportDraft, ImportTray) = try await draft([new], for: shelf)

        let own: DrumMap = .generalMIDI.assigning(.splash, toKey: key)
        let common: DrumMap = .generalMIDI.assigning(.china, toKey: key)
        try shelf.setDrumMap(own, of: id)
        try shelf.change { library in
            library.rename(song: id, to: "Mine")
            library.drumMap = common
        }
        #expect(try shelf.add(draft, drumMap: tray.drumMap) == id)

        #expect(shelf.library.song(id)?.title == "Mine")
        #expect(shelf.library.drumMap == common)
        #expect(try shelf.record(of: id).drumMap == own)
    }

    @Test("[SR-887067/AK-z8rw] keeps the place of a new recording when the open song still saves its loops")
    func keepsNewPlace() async throws {
        let shelf: SongShelf = try .init(store: store)
        let id: LibrarySong.ID = try await folder.importSong(keys: [], into: shelf)
        let opened: SongShelf.OpenedSong = try await shelf.open(id)
        let late: URL = try folder.writeSong("Late/Song", lateBy: 0.25)
        let (draft, tray): (ImportDraft, ImportTray) = try await draft(
            [late.appendingPathExtension("mid"), late.appendingPathExtension("wav")],
            for: shelf
        )
        _ = try shelf.add(draft, drumMap: tray.drumMap)
        let place: SongPlacement = try shelf.record(of: id).placement
        #expect(place != opened.record.placement)

        var session: PracticeSession = .init(song: opened.song, record: opened.record, settings: .standard)
        _ = session.handle(.addSectionStart(opened.song.practiceBars[2].range.lowerBound, name: "Break"))
        _ = session.handle(.loopBars(1..<3))
        try shelf.carryOver(session, of: id)

        let record: SongRecord = try shelf.record(of: id)
        #expect(record.placement == place)
        // The strokes start behind an empty bar now, and the section and the loop go with them.
        let next: SongShelf.OpenedSong = try await shelf.open(id)
        let song: Song = next.song
        #expect(song.sections.last?.range.lowerBound == song.practiceBars[3].range.lowerBound)
        let later: PracticeSession = .init(song: song, record: next.record, settings: .standard)
        #expect(later.loopBars == 2..<4)
    }

    @Test("[SR-be3d20/AK-kndm] leaves no files of a song behind that it could not save")
    func removesUnsavedSong() async throws {
        let shelf: SongShelf = try .init(store: store)
        // A folder in the place of the list lets no list be saved.
        try folder.write([1], to: "Store/library.json/file")

        await #expect(throws: (any Error).self) { try await folder.importSong(keys: [], into: shelf) }

        let songs: String = folder.url.appending(path: "Store/songs").path(percentEncoded: false)
        #expect(try FileManager.default.contentsOfDirectory(atPath: songs).isEmpty)
    }

    @Test("[SR-887067] keeps one recording when the new one has another format")
    func replacesOtherFormat() throws {
        let id: LibrarySong.ID = .init()
        let score: URL = try folder.write([1], to: "Song.mid")
        for (name, sound): (String, UInt8) in [("Song.mp3", 1), ("Song.wav", 2), ("Song.wav", 3)] {
            let audio: URL = try folder.write([sound], to: name)
            let files: SongFiles = .init(name: "Song", album: nil, midi: score, audio: audio, drums: nil)
            try store.take(files, with: .new, for: id)
        }

        let kept: URL = try #require(try store.files(of: id).audio)
        #expect(kept.pathExtension == "wav")
        #expect(try Data(contentsOf: kept) == Data([3]))
        let place: String = kept.deletingLastPathComponent().path(percentEncoded: false)
        let recordings: [String] = try FileManager.default.contentsOfDirectory(atPath: place)
            .filter { name in name.hasPrefix("band") }
        #expect(recordings == ["band.wav"])
    }
}
