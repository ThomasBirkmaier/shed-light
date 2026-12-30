import Foundation
import PracticeCore
import SongFolder

/// Keeps the data of the app as files in a folder.
final class FileStore: AppStore, FolderStore, SongStore {
    /// The names of the files.
    private enum FileName {
        static let settings: String = "settings.json"
        /// The start of the names of settings that some version of the app could not read.
        static let unreadableSettings: String = "settings-unreadable"
        static let demo: String = "demo.json"
        static let library: String = "library.json"
        /// What the library took from the folder in iCloud Drive.
        static let folderMemory: String = "folder.json"
        /// What the app heard in the recordings of this folder that wait for a song.
        static let folderHearing: String = "hearing.json"
        /// The folder that holds a folder for each song.
        static let songs: String = "songs"
        /// The changes and the progress in a song.
        static let record: String = "record.json"
        static let midi: String = "notes.mid"
        /// The recording keeps the extension of the drummer's file.
        static let audio: String = "band"
        /// The recording of the drums keeps the extension of the drummer's file, too.
        static let drums: String = "drums"
        /// The names that the files of a song have outside of the store.
        static let names: String = "names.json"
        /// The folder that holds the pictures of the albums and songs.
        static let pictures: String = "pictures"
    }

    /// The folder with the files.
    private let folder: URL
    /// Writes a value as text that a person can read, too.
    private let encoder: JSONEncoder = .init()
    /// Reads a value.
    private let decoder: JSONDecoder = .init()
    /// Tells whether the stored settings hold something that this version of the app cannot read.
    private var hasUnreadableSettings: Bool = false

    /// Uses a folder, which need not exist yet.
    init(folder: URL) {
        self.folder = folder
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    }

    func settings() throws -> AppSettings? {
        let file: URL = folder.appending(path: FileName.settings)
        do {
            return try read(AppSettings.self, from: file)
        } catch {
            hasUnreadableSettings = true
            let patient: JSONDecoder = .init()
            if let key: CodingUserInfoKey = PracticeSettings.skipsUnreadable {
                patient.userInfo[key] = true
            }
            return try patient.decode(AppSettings.self, from: Data(contentsOf: file))
        }
    }

    func save(settings: AppSettings) throws {
        let file: URL = folder.appending(path: FileName.settings)
        if hasUnreadableSettings {
            // A newer version of the app can perhaps read what this one is about to replace.
            try keepCopy(ofSettings: file)
            hasUnreadableSettings = false
        }
        try write(settings, to: file)
    }

    /// Copies the settings to a place that no other file has.
    private func keepCopy(ofSettings file: URL) throws {
        let manager: FileManager = .default
        guard manager.fileExists(atPath: file.path(percentEncoded: false)) else {
            return
        }
        var number: Int = 1
        var copy: URL
        repeat {
            copy = folder.appending(path: "\(FileName.unreadableSettings)-\(number).json")
            number += 1
        } while manager.fileExists(atPath: copy.path(percentEncoded: false))
        try manager.copyItem(at: file, to: copy)
    }

    func demoRecord() throws -> SongRecord? {
        try read(SongRecord.self, from: folder.appending(path: FileName.demo))
    }

    func save(demoRecord: SongRecord) throws {
        try write(demoRecord, to: folder.appending(path: FileName.demo))
    }

    func library() throws -> Library? {
        try read(Library.self, from: folder.appending(path: FileName.library))
    }

    func save(library: Library) throws {
        try write(library, to: folder.appending(path: FileName.library))
    }

    func folderMemory() throws -> FolderMemory? {
        try read(FolderMemory.self, from: folder.appending(path: FileName.folderMemory))
    }

    func save(folderMemory: FolderMemory) throws {
        try write(folderMemory, to: folder.appending(path: FileName.folderMemory))
    }

    func folderHearing() throws -> FolderHearing? {
        try read(FolderHearing.self, from: folder.appending(path: FileName.folderHearing))
    }

    func save(folderHearing: FolderHearing) throws {
        try write(folderHearing, to: folder.appending(path: FileName.folderHearing))
    }

    func record(of song: LibrarySong.ID) throws -> SongRecord? {
        try read(SongRecord.self, from: folder(of: song).appending(path: FileName.record))
    }

    func save(_ record: SongRecord, of song: LibrarySong.ID) throws {
        try write(record, to: folder(of: song).appending(path: FileName.record))
    }

    func files(of song: LibrarySong.ID) throws -> SongFiles {
        let place: URL = folder(of: song)
        var files: SongFiles = .init(
            name: FileName.midi,
            album: nil,
            midi: place.appending(path: FileName.midi),
            audio: try recording(FileName.audio, in: place),
            drums: try recording(FileName.drums, in: place)
        )
        files.originalNames = try names(in: place)
        return files
    }

    func take(_ files: SongFiles, with record: SongRecord, for song: LibrarySong.ID) throws {
        let manager: FileManager = .default
        let place: URL = folder(of: song)
        let isKnown: Bool = manager.fileExists(atPath: place.path(percentEncoded: false))
        // All files change at once, because a new MIDI file does not fit the old record and the old recording. So the
        // song has either all of the old files or all of the new ones, also if the app ends in between.
        let next: URL = nextFolder(of: song)
        try? manager.removeItem(at: next)
        defer { try? manager.removeItem(at: next) }
        if isKnown {
            try manager.copyItem(at: place, to: next)
        } else {
            try manager.createDirectory(at: next, withIntermediateDirectories: true)
        }
        var names: [SongPart: String] = try names(in: next)
        // A new recording alone comes with the MIDI file that is here already.
        if files.midi != place.appending(path: FileName.midi) {
            try put(files.midi, as: FileName.midi, in: next)
            names[.score] = files.midi.lastPathComponent
        }
        if let audio: URL = files.audio {
            try putRecording(audio, named: FileName.audio, in: next)
            names[.band] = audio.lastPathComponent
        }
        if let drums: URL = files.drums {
            try putRecording(drums, named: FileName.drums, in: next)
            names[.drums] = drums.lastPathComponent
        }
        try write(names, to: next.appending(path: FileName.names))
        try write(record, to: next.appending(path: FileName.record))
        if isKnown {
            _ = try manager.replaceItemAt(place, withItemAt: next)
        } else {
            try manager.moveItem(at: next, to: place)
        }
    }

    func save(_ names: FileNames, of song: LibrarySong.ID) throws {
        try write(names.byPart, to: folder(of: song).appending(path: FileName.names))
    }

    /// Copies a recording into the next folder of a song, where it takes the place of the old one.
    private func putRecording(_ file: URL, named name: String, in folder: URL) throws {
        if let old: URL = try recording(name, in: folder) {
            try FileManager.default.removeItem(at: old)
        }
        try put(file, as: "\(name).\(file.pathExtension)", in: folder)
    }

    /// Copies a file into the next folder of a song, where it takes the place of one with the same name.
    private func put(_ file: URL, as name: String, in folder: URL) throws {
        let manager: FileManager = .default
        let place: URL = folder.appending(path: name)
        if manager.fileExists(atPath: place.path(percentEncoded: false)) {
            try manager.removeItem(at: place)
        }
        try manager.copyItem(at: file, to: place)
    }

    func removeDrums(of song: LibrarySong.ID) throws {
        let place: URL = folder(of: song)
        guard let drums: URL = try recording(FileName.drums, in: place) else {
            return
        }
        try FileManager.default.removeItem(at: drums)
        var names: [SongPart: String] = try names(in: place)
        names[.drums] = nil
        try write(names, to: place.appending(path: FileName.names))
    }

    func picture(_ id: UUID) throws -> Data { try Data(contentsOf: file(ofPicture: id)) }

    func save(picture: Data, as id: UUID) throws {
        let file: URL = file(ofPicture: id)
        try FileManager.default.createDirectory(
            at: file.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try picture.write(to: file, options: .atomic)
    }

    func removePicture(_ id: UUID) throws {
        try FileManager.default.removeItem(at: file(ofPicture: id))
    }

    /// Returns the place of a picture.
    private func file(ofPicture id: UUID) -> URL {
        folder
            .appending(path: FileName.pictures, directoryHint: .isDirectory)
            .appending(path: id.uuidString)
            .appendingPathExtension("jpg")
    }

    func remove(_ song: LibrarySong.ID) throws {
        try? FileManager.default.removeItem(at: nextFolder(of: song))
        try FileManager.default.removeItem(at: folder(of: song))
    }

    /// Returns the folder of a song.
    private func folder(of song: LibrarySong.ID) -> URL { songFolder(song.uuidString) }

    /// Returns the folder in which the next version of a song gets ready.
    ///
    /// It lies beside that of the song, so that the two can change places in one step. If the app ends in between,
    /// the next version finds it by its name and starts anew.
    private func nextFolder(of song: LibrarySong.ID) -> URL { songFolder("\(song.uuidString).next") }

    /// Returns a folder beside those of the songs.
    private func songFolder(_ name: String) -> URL {
        folder
            .appending(path: FileName.songs, directoryHint: .isDirectory)
            .appending(path: name, directoryHint: .isDirectory)
    }

    /// Reads the names that the files of a song have outside of the store.
    private func names(in folder: URL) throws -> [SongPart: String] {
        try read([SongPart: String].self, from: folder.appending(path: FileName.names)) ?? [:]
    }

    /// Finds a recording of a song, or returns nothing if the song has none.
    private func recording(_ name: String, in folder: URL) throws -> URL? {
        try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
            .first { file in file.deletingPathExtension().lastPathComponent == name }
    }

    /// Reads a value from a file, or returns nothing if the file does not exist.
    private func read<Value: Decodable>(_ type: Value.Type, from file: URL) throws -> Value? {
        guard FileManager.default.fileExists(atPath: file.path(percentEncoded: false)) else {
            return nil
        }
        return try decoder.decode(type, from: Data(contentsOf: file))
    }

    /// Writes a value to a file, so that either the old or the new content is there at any time.
    private func write(_ value: some Encodable, to file: URL) throws {
        try FileManager.default.createDirectory(
            at: file.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try encoder.encode(value).write(to: file, options: .atomic)
    }
}
