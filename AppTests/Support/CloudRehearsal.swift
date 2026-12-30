import Foundation
import PracticeCore
import SongFolder

@testable import ShedLight

/// A folder that a drummer fills, together with a library that follows it.
struct CloudRehearsal {
    /// The name of the folder of the app.
    private static let folder: String = "Cloud"
    /// The bars that the drummer marks.
    private static let loop: Range<Int> = 1..<3

    /// Keeps the library.
    let store: FileStore
    /// The library.
    let shelf: SongShelf
    /// The practice of the drummer.
    let stage: TestStage = .init()
    /// Follows the folder.
    let keeper: FolderKeeper

    /// The files of the test.
    private let files: WorkFolder
    /// Reads the folder.
    private let reader: FolderReader

    /// The songs of the library in the order in which they came.
    var songs: [LibrarySong] { shelf.library.songs }

    /// The names of the albums with the titles of their songs.
    var albums: [String: [String]] {
        .init(
            uniqueKeysWithValues: shelf.library.albums.map { album in
                (album.name, shelf.library.songs(album.songs).map(\.title))
            }
        )
    }

    /// Prepares an empty folder and an empty library.
    init() throws {
        files = try WorkFolder()
        reader = FolderReader(root: files.url.appending(path: Self.folder, directoryHint: .isDirectory))
        store = FileStore(folder: files.url.appending(path: "Store"))
        shelf = try SongShelf(store: store)
        keeper = FolderKeeper(intake: try FolderIntake(for: shelf, store: store, stage: stage))
    }

    /// Ends the app and starts it again.
    ///
    /// - Parameter stage: The practice of the drummer after the start.
    /// - Returns: What follows the folder from then on.
    /// - Throws: An error that fails the test.
    func restart(on stage: TestStage) throws -> FolderKeeper {
        FolderKeeper(intake: try FolderIntake(for: shelf, store: store, stage: stage))
    }

    /// Writes the MIDI file and the recording of a song into the folder.
    func writeSong(_ path: String) throws {
        _ = try files.writeSong("\(Self.folder)/\(path)", lateBy: 0)
    }

    /// Writes a MIDI file into the folder.
    func writeScore(_ path: String, bars: Int, keys: [UInt8]) throws {
        try write(MIDIFile.bytes(bars: bars, keys: keys), to: path)
    }

    /// Writes a MIDI file with one stroke on some beats and a recording with a click for each of them.
    ///
    /// - Parameters:
    ///   - beats: The beats with a stroke, counted from 0.
    ///   - score: The path of the MIDI file.
    ///   - recordings: The paths of the recordings, which all hold the same.
    /// - Throws: An error that fails the test.
    func writeStrokes(on beats: Set<Int>, to score: String, _ recordings: String...) throws {
        let bars: Int = 8
        let beatCount: Int = 32
        let secondsPerBeat: Double = 0.5
        let rests: Set<Int> = Set(0..<beatCount).subtracting(beats)
        try write(
            MIDIFile.bytes(bars: bars, keys: [], rests: rests, secondsPerBeat: secondsPerBeat),
            to: score
        )
        for recording: String in recordings {
            let sound: [UInt8] = WAVFile.bytes(
                clicks: beats.sorted().map { beat in Double(beat) * secondsPerBeat },
                duration: Double(beatCount) * secondsPerBeat
            )
            try write(sound, to: recording)
        }
    }

    /// Writes a file into the folder.
    func write(_ bytes: [UInt8], to path: String) throws {
        try files.write(bytes, to: "\(Self.folder)/\(path)")
    }

    /// Writes a file into the folder with a time that is later than that of all files from before.
    ///
    /// The app counts whole seconds, and a test writes several files in one.
    func export(_ bytes: [UInt8], to path: String) throws {
        let aMinute: Double = 60
        try write(bytes, to: path)
        try FileManager.default.setAttributes(
            [.modificationDate: Date.now.addingTimeInterval(aMinute)],
            ofItemAtPath: reader.root.appending(path: path).path(percentEncoded: false)
        )
    }

    /// Puts a file from outside into the folder.
    func put(_ file: URL, as path: String) throws {
        try write([UInt8](Data(contentsOf: file)), to: path)
    }

    /// Puts a file or a folder at another place in the folder.
    func move(_ path: String, to target: String) throws {
        try FileManager.default.moveItem(
            at: reader.root.appending(path: path),
            to: reader.root.appending(path: target)
        )
    }

    /// Takes a file out of the folder.
    func remove(_ path: String) throws {
        try FileManager.default.removeItem(at: reader.root.appending(path: path))
    }

    /// Returns the place at which the app keeps a file about the library.
    func storedFile(_ name: String) -> URL { files.url.appending(path: "Store/\(name)") }

    /// Looks into the folder.
    func look() async throws -> FolderLook { try await reader.look() }

    /// Looks into the folder and learns of each file that the library copies afterwards.
    func look(_ copied: @escaping @MainActor () -> Void) async throws -> FolderLook {
        FolderLook(files: try await look().files, source: WatchedSource(source: reader, copied: copied))
    }

    /// Looks into the folder after iCloud has taken all files off the iPhone, and learns which ones the library wants.
    func lookWithoutFiles(_ fetched: @escaping @MainActor ([FilePlace]) -> Void) async throws -> FolderLook {
        let away: [FolderFile] = try await look().files.map { file in
            FolderFile(place: file.place, kind: file.kind, version: file.version, isHere: false)
        }
        return FolderLook(files: away, source: AwaySource(fetched: fetched))
    }

    /// Lets the library follow the folder.
    func sync() async throws {
        await keeper.take(try await look())
        await keeper.finish()
    }

    /// Lets the library follow the folder, into which another file comes as soon as the library reads the first one.
    func sync(whileAdding file: URL, as path: String) async throws {
        var newer: Task<Void, any Error>?
        let old: FolderLook = try await look {
            if newer == nil {
                newer = Task {
                    try put(file, as: path)
                    await keeper.take(try await look())
                }
            }
        }
        await keeper.take(old)
        await keeper.finish()
        try await newer?.value
        await keeper.finish()
    }

    /// Returns the number of bars of the only song.
    func barCount() async throws -> Int {
        guard let song: LibrarySong = songs.first, songs.count == 1 else {
            return 0
        }
        return try await shelf.open(song.id).song.practiceBars.count
    }

    /// Lets the drummer mark a loop in a song and add a section to it.
    func practice(_ song: LibrarySong.ID) async throws {
        var session: PracticeSession = try await session(of: song)
        let bar: PracticeBar = session.song.practiceBars[Self.loop.lowerBound]
        _ = session.handle(.addSectionStart(bar.range.lowerBound, name: "Break"))
        _ = session.handle(.loopBars(Self.loop))
        try shelf.save(session, of: song)
    }

    /// Tells whether a song still has the loop and the section of the drummer.
    func isPracticed(_ song: LibrarySong.ID) async throws -> Bool {
        let session: PracticeSession = try await session(of: song)
        return session.loopBars == Self.loop && session.record.edits.addedMarkers.map(\.name) == ["Break"]
    }

    /// Opens a song as the drummer finds it.
    private func session(of song: LibrarySong.ID) async throws -> PracticeSession {
        let opened: SongShelf.OpenedSong = try await shelf.open(song)
        return PracticeSession(song: opened.song, record: opened.record, settings: .standard)
    }

    /// Returns the drum of the first stroke of each song, by the title.
    func firstDrums() async throws -> [String: DrumInstrument] {
        var drums: [String: DrumInstrument] = [:]
        for song: LibrarySong in songs {
            drums[song.title] = try await shelf.open(song.id).song.score.notes.first?.instrument
        }
        return drums
    }

    /// Takes a song into the library by hand.
    func importSong(_ name: String, from folder: String?) async throws {
        let place: String = folder.map { folder in "Hand/\(folder)" } ?? "Hand"
        _ = try files.writeSong("\(place)/\(name)", lateBy: 0)
        let tray: ImportTray = files.tray(for: shelf)
        let url: URL = files.url.appending(path: place, directoryHint: .isDirectory)
        if folder == nil {
            // Files that the drummer chooses one by one belong to no album.
            let content: [URL] = try FileManager.default.contentsOfDirectory(
                at: url,
                includingPropertiesForKeys: nil
            )
            await tray.add(content)
        } else {
            await tray.add([url])
        }
        for draft: ImportDraft in tray.ready {
            _ = try shelf.add(draft, drumMap: tray.drumMap)
        }
    }

    /// Replaces the recording of a song by hand with one that has the same length and another sound.
    func replaceRecording(of song: LibrarySong.ID, withFileNamed name: String) async throws {
        let beatCount: Int = 32
        let sound: [Int16] = WAVFile.samples(ofNoise: Double(beatCount) * MIDIFile.secondsPerBeat)
        let file: URL = try files.write(WAVFile.bytes(of: sound), to: "Hand/\(name).wav")
        let tray: ImportTray = files.tray(for: shelf, replacing: song)
        await tray.add(file, as: .band, for: nil)
        for draft: ImportDraft in tray.ready {
            _ = try shelf.add(draft, drumMap: tray.drumMap)
        }
    }
}
