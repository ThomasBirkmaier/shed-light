import Foundation
import PracticeCore
import SongFolder
import Testing

@testable import ShedLight

/// Checks how files become songs.
@Suite("Import")
struct ImportTests {
    /// The files of the test.
    private let folder: WorkFolder
    /// The library that the songs are for.
    private let shelf: SongShelf
    /// The tray that the files come into.
    private let tray: ImportTray

    /// Prepares an empty library and an empty tray.
    init() throws {
        folder = try WorkFolder()
        shelf = try SongShelf(store: FileStore(folder: folder.url.appending(path: "Store")))
        tray = folder.tray(for: shelf)
    }

    /// Returns a file that exists only by name.
    private static func file(_ name: String, _ kind: ImportFile.Kind, in album: String? = nil) -> ImportFile {
        ImportFile(url: URL(filePath: "/\(album ?? "")/\(name)"), kind: kind, album: album)
    }

    @Test("[SR-ed4576/AK-k52w] joins files with the same name")
    func joinsEqualNames() {
        let pairing: ImportPairing = .init([
            Self.file("Outro.wav", .audio), Self.file("Intro.mid", .midi),
            Self.file("Outro.mid", .midi), Self.file("Intro.wav", .audio)
        ])

        #expect(pairing.songs.map(\.name) == ["Intro", "Outro"])
        #expect(pairing.songs.map(\.audio?.lastPathComponent) == ["Intro.wav", "Outro.wav"])
        #expect(pairing.leftovers.isEmpty)
    }

    @Test("[SR-ed4576/AK-fhj1] joins the only two files")
    func joinsOnlyFiles() {
        let pairing: ImportPairing = .init([
            Self.file("Drums.mid", .midi), Self.file("My Song.mp3", .audio)
        ])

        #expect(pairing.songs.map(\.name) == ["My Song"])
        #expect(pairing.songs.first?.audio?.lastPathComponent == "My Song.mp3")
    }

    @Test("[SR-ed4576/AK-mmqc] leaves an audio file over that could belong to two songs")
    func leavesDoubtfulFile() {
        let pairing: ImportPairing = .init([
            Self.file("One.mid", .midi), Self.file("Two.mid", .midi), Self.file("Three.wav", .audio)
        ])

        #expect(pairing.songs.map(\.name) == ["One", "Two"])
        #expect(pairing.songs.allSatisfy { song in song.audio == nil })
        #expect(pairing.leftovers.map(\.name) == ["Three"])
    }

    @Test("[SR-ed4576/AK-zpqr] makes an album of a folder")
    func makesAlbum() async throws {
        try folder.write(MIDIFile.bytes(bars: 2, keys: []), to: "Album/One.mid")
        try folder.write(MIDIFile.bytes(bars: 2, keys: []), to: "Album/Two.mid")

        await tray.add([folder.url.appending(path: "Album", directoryHint: .isDirectory)])

        #expect(tray.drafts.map(\.files.name) == ["One", "Two"])
        #expect(tray.drafts.map(\.files.album) == ["Album", "Album"])
    }

    @Test("[SR-6c4176/AK-rqpj] names what the files hold")
    func namesContent() async throws {
        await tray.add([try folder.write(MIDIFile.bytes(bars: 24, keys: []), to: "Song.mid")])

        let words: [String] = ImportFindings(try #require(tray.drafts.first?.reading)).list.map(\.text)
        #expect(words.contains("24 bars in 4/4"))
        #expect(words.contains("120 BPM throughout"))
    }

    @Test("[SR-6c4176/AK-j3jc] names where the MIDI file starts in the audio")
    func namesDistance() async throws {
        let delay: Double = 4.11
        let song: URL = try folder.writeSong("Song", lateBy: delay)

        await tray.add([song.appendingPathExtension("mid"), song.appendingPathExtension("wav")])

        let reading: SongReading = try #require(tray.drafts.first?.reading)
        let distance: Double = try #require(reading.alignment).offset
        #expect(abs(distance - delay) < 0.005)
        let words: [String] = ImportFindings(reading).list.map(\.text)
        let seconds: String = distance.formatted(.number.precision(.fractionLength(2)))
        #expect(words.contains("The MIDI file starts \(seconds) seconds into the audio"))
        #expect(words.contains { text in text.hasPrefix("The first stroke is on beat 1 of bar 3") })
    }

    @Test("[SR-6c4176] asks the drummer to look at the notes if the audio does not fit")
    func namesDoubt() async throws {
        let score: URL = try folder.writeSong("Song", lateBy: 0).appendingPathExtension("mid")
        let sound: URL = try folder.write(WAVFile.bytes(clicks: [1.3], duration: 16), to: "Song.wav")

        await tray.add([score, sound])

        let reading: SongReading = try #require(tray.drafts.first?.reading)
        #expect(try !#require(reading.alignment).isReliable)
        let findings: [ImportFindings.Finding] = ImportFindings(reading).list
        #expect(findings.contains { finding in !finding.isFine && finding.text.contains("not sure") })
    }

    @Test("[SR-6c4176/AK-m1f2] names the reason for a damaged file")
    func namesDamage() async throws {
        await tray.add([try folder.write([1, 2, 3], to: "Broken.mid")])

        guard case .failed(let reason) = try #require(tray.drafts.first).state else {
            Issue.record("The app took a damaged file.")
            return
        }
        #expect(!reason.isEmpty)
        #expect(tray.ready.isEmpty)
    }

    @Test("[SR-b3e2f5/AK-w76c] names an unknown key with its strokes")
    func namesUnknownKey() async throws {
        await tray.add([try folder.write(MIDIFile.bytes(bars: 2, keys: [90, 90]), to: "Song.mid")])

        #expect(tray.unknownKeys == [90: 2])
    }

    @Test("[SR-b3e2f5/AK-fvbb] gives the strokes on an unknown key the chosen drum and keeps the choice")
    func assignsUnknownKey() async throws {
        await tray.add([try folder.write(MIDIFile.bytes(bars: 2, keys: [90, 90]), to: "Song.mid")])
        await tray.assign(.china, toKey: 90)
        let draft: ImportDraft = try #require(tray.ready.first)
        _ = try shelf.add(draft, drumMap: tray.drumMap)

        let notes: [DrumNote] = try #require(draft.reading).song.score.notes
        #expect(notes.count { note in note.instrument == .china } == 2)
        #expect(shelf.library.drumMap == tray.drumMap)
    }

    @Test("[SR-b3e2f5/AK-hs7f] reads a song with the drum map that comes with it")
    func usesDrumMap() async throws {
        let map: URL = try folder.write(Array("MAP_KeyMap_060 = 69".utf8), to: "Kit.AD2Map")
        let song: URL = try folder.write(MIDIFile.bytes(bars: 2, keys: [60]), to: "Song.mid")

        await tray.add([song, map])

        #expect(tray.drafts.first?.reading?.song.score.notes.first?.instrument == .china)
        #expect(tray.drumMapName == "Kit")
        #expect(shelf.library.drumMap.instruments == [60: .china])
    }

    @Test("[SR-b3e2f5/AK-fy7y] keeps a drum map that comes without a song")
    func keepsDrumMap() async throws {
        await tray.add([try folder.write(Array("MAP_KeyMap_060 = 69".utf8), to: "Kit.AD2Map")])

        #expect(shelf.library.drumMap.instruments == [60: .china])
        #expect(tray.drafts.isEmpty)
    }

    @Test("[SR-ed4576/AK-qrb2] takes a file with the same name in place of the one before")
    func replacesFile() async throws {
        await tray.add([try folder.write(MIDIFile.bytes(bars: 2, keys: []), to: "Old/Song.mid")])
        await tray.add([try folder.write(MIDIFile.bytes(bars: 4, keys: []), to: "New/Song.mid")])

        #expect(tray.drafts.map { draft in draft.reading?.song.practiceBars.count } == [4])
    }

    @Test("[SR-34a996/AK-r9vr] names a missing file and takes the others")
    func takesOthers() async throws {
        let song: URL = try folder.write(MIDIFile.bytes(bars: 2, keys: []), to: "Song.mid")

        await tray.add([folder.url.appending(path: "Missing.mid"), song])

        #expect(tray.ready.map(\.title) == ["Song"])
        #expect(tray.problems.count == 1)
        #expect(tray.problems.first?.contains("Missing.mid") == true)
    }

    @Test("[SR-34a996/AK-r9vr] keeps the message about a file when the next one comes at once")
    func keepsProblems() async throws {
        let song: URL = try folder.write(MIDIFile.bytes(bars: 2, keys: []), to: "Song.mid")
        let missing: URL = folder.url.appending(path: "Missing.mid")

        let first: Task<Void, Never> = .init { await tray.add([missing]) }
        let second: Task<Void, Never> = .init { await tray.add([song]) }
        await first.value
        await second.value
        #expect(tray.ready.map(\.title) == ["Song"])
        #expect(tray.problems.count == 1)

        await tray.add([song])
        #expect(tray.problems.isEmpty)
    }

    @Test("[SR-34a996/AK-ckjf] takes no text file")
    func refusesText() async throws {
        await tray.add([try folder.write([65], to: "Notes.txt")])

        #expect(tray.drafts.isEmpty)
        #expect(!tray.problems.isEmpty)
    }

    @Test("[SR-34a996/AK-zrrp] knows a file by its extension")
    func knowsExtensions() {
        let kinds: [ImportFile.Kind?] = ["mid", "midi", "mp3", "wav", "aif", "m4a", "AD2Map"].map { name in
            ImportFile.Kind(URL(filePath: "/Song.\(name)"))
        }

        #expect(kinds == [.midi, .midi, .audio, .audio, .audio, .audio, .drumMap])
    }

    @Test("[SR-046978/AK-hs67] takes title, album and order from the recordings")
    func usesTags() async throws {
        for (file, track): (String, Int) in [("a", 2), ("b", 1)] {
            let sound: [UInt8] = MP3File.bytes(
                title: "Song \(track)",
                album: "My Album",
                track: "\(track)/2"
            )
            try folder.write(sound, to: "\(file).mp3")
            try folder.write(MIDIFile.bytes(bars: 2, keys: []), to: "\(file).mid")
        }

        await tray.add(["a.mp3", "a.mid", "b.mp3", "b.mid"].map { name in folder.url.appending(path: name) })
        for draft: ImportDraft in tray.ready {
            _ = try shelf.add(draft, drumMap: tray.drumMap)
        }

        #expect(shelf.library.albums.map(\.name) == ["My Album"])
        #expect(shelf.library.songs(inAlbumNamed: "My Album").map(\.title) == ["Song 1", "Song 2"])
    }

    @Test(
        "[SR-046978/AK-hs67] reads the track that an M4A file stores",
        arguments: [
            ([0, 0, 0, 2, 0, 12, 0, 0], 2), ([0, 0, 1, 2, 0, 0, 0, 0], 258), ([0, 0, 0, 0, 0, 12, 0, 0], nil)
        ]
    )
    func readsStoredTrack(bytes: [UInt8], track: Int?) {
        #expect(SongTags.track(in: Data(bytes)) == track)
        #expect(SongTags.track(in: Data(bytes.dropFirst(4))) == nil)
    }

    @Test("[SR-046978/AK-t1qy] keeps the title that the drummer entered and the album of a folder")
    func keepsOwnTitle() async throws {
        let sound: [UInt8] = MP3File.bytes(title: "Song", album: "Tags", track: "1")
        try folder.write(sound, to: "Folder/a.mp3")
        try folder.write(MIDIFile.bytes(bars: 2, keys: []), to: "Folder/a.mid")
        let place: URL = folder.url.appending(path: "Folder", directoryHint: .isDirectory)
        await tray.add([place])
        let draft: ImportDraft = try #require(tray.drafts.first)
        #expect(draft.title == "Song")
        draft.title = "Mine"

        await tray.add([try folder.write(MIDIFile.bytes(bars: 4, keys: []), to: "Other/b.mid")])

        #expect(tray.drafts.map(\.title).contains("Mine"))
        #expect(draft.album == "Folder")
    }

    @Test(
        "[SR-046978/AK-x76r] keeps the title that the drummer entered when all files come again",
        arguments: [["Song.mid"], ["Song.mid", "Song.wav"]]
    )
    func keepsTitleOfNewFiles(names: [String]) async throws {
        _ = try folder.writeSong("Song", lateBy: 0)
        let files: [URL] = names.map { name in folder.url.appending(path: name) }
        await tray.add(files + [try folder.write(MIDIFile.bytes(bars: 2, keys: []), to: "Song 2.mid")])
        try #require(tray.drafts.first).title = "Mine"

        await tray.add(files)

        #expect(tray.drafts.map(\.title) == ["Mine", "Song 2"])
    }

    @Test("[SR-046978/AK-mn0c] puts a song from the folder at the place of its track")
    func ordersSongsFromFolder() async throws {
        let cloud: CloudRehearsal = try .init()
        for (file, track): (String, Int) in [("a", 2), ("b", 3), ("c", 1)] {
            let sound: [UInt8] = MP3File.bytes(title: "Song \(track)", album: "Tags", track: "\(track)/3")
            try cloud.write(sound, to: "Album/\(file).mp3")
            try cloud.writeScore("Album/\(file).mid", bars: 2, keys: [])
            try await cloud.sync()
        }

        #expect(cloud.albums == ["Album": ["Song 1", "Song 2", "Song 3"]])
    }
}
