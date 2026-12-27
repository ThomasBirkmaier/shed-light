import Foundation
import PracticeCore
import SongFolder

/// Keeps the data of the app as files in a folder.
final class FileStore: AppStore, FolderStore, SongStore {
    /// The names of the files.
    private enum FileName {
        static let settings: String = "settings.json"
        static let demo: String = "demo.json"
        static let library: String = "library.json"
        /// What the library took from the folder in iCloud Drive.
        static let folderMemory: String = "folder.json"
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

    /// Uses a folder, which need not exist yet.
    init(folder: URL) {
        self.folder = folder
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    }

    func settings() throws -> AppSettings? {
        try read(AppSettings.self, from: folder.appending(path: FileName.settings))
    }

    func save(settings: AppSettings) throws {
        try write(settings, to: folder.appending(path: FileName.settings))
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

    func take(_ files: SongFiles, for song: LibrarySong.ID) throws {
        let manager: FileManager = .default
        let place: URL = folder(of: song)
        try manager.createDirectory(at: place, withIntermediateDirectories: true)
        let midi: URL = place.appending(path: FileName.midi)
        var names: [SongPart: String] = try names(in: place)
        // A new recording alone comes with the MIDI file that is here already.
        if files.midi != midi {
            try put(files.midi, at: midi, insteadOf: midi)
            names[.score] = files.midi.lastPathComponent
        }
        if let audio: URL = files.audio {
            try putRecording(audio, named: FileName.audio, in: place)
            names[.band] = audio.lastPathComponent
        }
        if let drums: URL = files.drums {
            try putRecording(drums, named: FileName.drums, in: place)
            names[.drums] = drums.lastPathComponent
        }
        try write(names, to: place.appending(path: FileName.names))
    }

    func save(_ names: FileNames, of song: LibrarySong.ID) throws {
        try write(names.byPart, to: folder(of: song).appending(path: FileName.names))
    }

    /// Copies a recording into the folder of a song, where it takes the place of the old one.
    private func putRecording(_ file: URL, named name: String, in folder: URL) throws {
        let target: URL = folder.appending(path: "\(name).\(file.pathExtension)")
        try put(file, at: target, insteadOf: try recording(name, in: folder))
    }

    /// Copies a file into the store, where it takes the place of the old one in a single step.
    ///
    /// So the song has one of the two at any time, also if the room is not enough or the app ends in between.
    private func put(_ file: URL, at place: URL, insteadOf old: URL?) throws {
        let manager: FileManager = .default
        let copy: URL = place.deletingLastPathComponent().appending(path: UUID().uuidString)
        defer { try? manager.removeItem(at: copy) }
        try manager.copyItem(at: file, to: copy)
        if manager.fileExists(atPath: place.path(percentEncoded: false)) {
            _ = try manager.replaceItemAt(place, withItemAt: copy)
        } else {
            try manager.moveItem(at: copy, to: place)
        }
        if let old: URL, old.lastPathComponent != place.lastPathComponent {
            try manager.removeItem(at: old)
        }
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
        try FileManager.default.removeItem(at: folder(of: song))
    }

    /// Returns the folder of a song.
    private func folder(of song: LibrarySong.ID) -> URL {
        folder
            .appending(path: FileName.songs, directoryHint: .isDirectory)
            .appending(path: song.uuidString, directoryHint: .isDirectory)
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
