import struct Foundation.CocoaError
import struct Foundation.Date
import struct Foundation.UUID

@testable import SongFolder

/// A folder that a drummer fills, together with a library that takes everything from it.
struct TestFolder {
    /// The songs of the library with the path of each file, by the part that it holds.
    private(set) var library: [UUID: [SongPart: String]] = [:]
    /// What the library took.
    var memory: FolderMemory = .init()
    /// What the drummer decided.
    var decisions: [SongChange] = []
    /// What the app found by what the files hold.
    var matches: [SongChange] = []

    /// The files by their paths.
    private var files: [String: FolderFile] = [:]
    /// The time of the last change in the folder, in seconds.
    private var second: Double = 0

    /// What the library should take now.
    var plan: FolderPlan {
        FolderPlan(
            Array(files.values),
            memory: memory,
            songs: Set(library.keys),
            decisions: decisions,
            matches: matches
        )
    }

    /// The paths of the MIDI file, the band and the drums of each song, in the order of the MIDI files.
    var songs: [[String?]] {
        library.values.map { files in [files[.score], files[.band], files[.drums]] }
            .sorted { first, second in (first[0] ?? "") < (second[0] ?? "") }
    }

    /// The reasons why files are not in the library, by their paths.
    var waiting: [String: WaitingFile.Reason] {
        .init(uniqueKeysWithValues: plan.waiting.map { file in (file.place.path, file.reason) })
    }

    /// Returns what the app can do with a file, by its extension.
    private static func kind(of path: String) -> ImportFile.Kind {
        path.hasSuffix(".mid") ? .midi : path.hasSuffix(".AD2Map") ? .drumMap : .audio
    }

    /// Writes files with new content.
    mutating func write(_ paths: String...) throws {
        for path: String in paths {
            try announce(path)
            try fetch(path)
        }
    }

    /// Writes a file with new content on a computer whose clock is a day ahead.
    mutating func writeAhead(_ path: String) throws {
        let day: Double = 86_400
        let version: FileVersion = .init(size: 1, changed: Date(timeIntervalSince1970: second + day))
        try put(path, version: version, isHere: true)
    }

    /// Writes a file with new content that the iPhone knows, but has not fetched yet.
    mutating func announce(_ path: String) throws {
        second += 1
        let version: FileVersion = .init(size: 1, changed: Date(timeIntervalSince1970: second))
        try put(path, version: version, isHere: false)
    }

    /// Lets the iPhone learn that a file has a newer version, and nothing about this version.
    mutating func lose(_ path: String) throws {
        try put(path, version: .unknown, isHere: false)
    }

    /// Remembers all files of a deleted song as they are now.
    mutating func skip(_ song: UUID) {
        memory.skip(song, in: Array(files.values), for: Set(library.keys))
    }

    /// Remembers the files that a deleted song does not get any more.
    mutating func skip(_ change: SongChange, of song: UUID) {
        memory.skip(change, of: song, in: Array(files.values), for: Set(library.keys))
    }

    /// Puts a version of a file into the folder.
    private mutating func put(_ path: String, version: FileVersion, isHere: Bool) throws {
        files[path] = FolderFile(
            place: try place(path),
            kind: Self.kind(of: path),
            version: version,
            isHere: isHere
        )
    }

    /// Returns a place, or fails the test.
    func place(_ path: String) throws -> FilePlace {
        guard let place: FilePlace = .init(path: path) else {
            throw CocoaError(.fileNoSuchFile)
        }
        return place
    }

    /// Returns a file, or fails the test.
    func file(_ path: String) throws -> FolderFile {
        guard let file: FolderFile = files[path] else {
            throw CocoaError(.fileNoSuchFile)
        }
        return file
    }

    /// Ends the transfer of a file.
    mutating func fetch(_ path: String) throws {
        if let file: FolderFile = files[path] {
            try put(path, version: file.version, isHere: true)
        }
    }

    /// Takes a file out of the folder, or puts it at another place.
    mutating func move(_ path: String, to target: String?) throws {
        let file: FolderFile? = files.removeValue(forKey: path)
        if let target: String, let file: FolderFile {
            try put(target, version: file.version, isHere: file.isHere)
        }
    }

    /// Copies a file with its time, as the Finder does.
    mutating func copy(_ path: String, to target: String) throws {
        if let file: FolderFile = files[path] {
            try put(target, version: file.version, isHere: file.isHere)
        }
    }

    /// Lets the drummer decide about some files.
    mutating func decide(_ decision: SongChange) {
        decisions.removeAll(where: decision.excludes)
        decisions.append(decision.chosen(at: Date(timeIntervalSince1970: second)))
    }

    /// Finds the files at new places, as the app does before each comparison.
    mutating func follow() -> [SongMove] {
        memory.follow(Array(files.values), for: Set(library.keys))
    }

    /// Finds the files of a song with other names than the library knows, and returns their names.
    func filesWithOtherNames(of song: UUID, than names: FileNames) -> [SongPart: String] {
        memory.filesWithOtherNames(of: song, than: names, in: Array(files.values)).mapValues(\.place.fileName)
    }

    /// Lets the library take everything that is ready, and returns the number of songs that changed.
    @discardableResult
    mutating func sync() -> Int {
        let changes: [SongChange] = plan.changes
        for change: SongChange in changes {
            let song: UUID = change.song ?? UUID()
            library[song, default: [:]].merge(change.files.mapValues(\.place.path)) { _, new in new }
            memory.remember(change, of: song)
        }
        decisions = plan.decisions
        memory.remember(needlessFilesIn: plan)
        return changes.count
    }

    /// Deletes all songs of the library but some.
    mutating func deleteSongs(besides kept: Set<UUID>) {
        library = library.filter { song, _ in kept.contains(song) }
    }
}
