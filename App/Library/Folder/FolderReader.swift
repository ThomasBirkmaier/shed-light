import Foundation
import SongFolder

/// Reads the files in a folder that iCloud keeps, or in any other folder.
nonisolated struct FolderReader: SongSource {
    /// What the app asks about each file.
    private static let keys: Set<URLResourceKey> = [
        .contentModificationDateKey, .fileSizeKey, .isDirectoryKey, .ubiquitousItemDownloadingStatusKey
    ]
    /// The folder at the start of a path that stands for the same place as the path without it.
    private static let aliasFolder: String = "private"

    /// The folder.
    let root: URL

    /// Asks the system about a file, also about one that is not on the iPhone.
    private static func values(of file: URL) throws -> URLResourceValues {
        var place: URL = file
        // A place remembers its first answers.
        place.removeAllCachedResourceValues()
        return try place.promisedItemResourceValues(forKeys: keys)
    }

    /// Returns the version that the answers of the system describe.
    private static func version(_ values: URLResourceValues) -> FileVersion? {
        guard let size: Int = values.fileSize, let changed: Date = values.contentModificationDate else {
            return nil
        }
        return FileVersion(size: size, changed: changed)
    }

    /// Returns the names of the folders that lead to a place, always in the same spelling.
    private static func names(of place: URL) -> [String] {
        let names: [String] = place.pathComponents.filter { name in name != "/" }
        return names.first == aliasFolder ? Array(names.dropFirst()) : names
    }

    /// Finds out what the app has to know about files.
    ///
    /// - Parameter places: The places of files and folders.
    /// - Returns: The files that the app can use, each of them once.
    @concurrent
    func files(at places: [URL]) async -> [FolderFile] {
        var known: Set<FilePlace> = []
        return places.compactMap(file).filter { file in known.insert(file.place).inserted }
    }

    @concurrent
    func fetch(_ places: [FilePlace]) async {
        for place: FilePlace in places {
            // The system goes on by itself after a lost connection, and the next look asks for the file again.
            try? FileManager.default.startDownloadingUbiquitousItem(at: root.appending(path: place.path))
        }
    }

    @concurrent
    func copy(_ file: FolderFile, into folder: URL) async throws -> URL {
        let copy: URL = folder.appending(path: file.place.fileName)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try NSFileCoordinator.read(root.appending(path: file.place.path)) { place in
            guard let now: URLResourceValues = try? Self.values(of: place), Self.version(now) == file.version
            else {
                throw FolderError.changed
            }
            try FileManager.default.copyItem(at: place, to: copy)
        }
        return copy
    }

    /// Finds out what the app has to know about a file, or returns nothing if the app cannot use it.
    private func file(at url: URL) -> FolderFile? {
        guard let kind: ImportFile.Kind = .init(url), let place: FilePlace = place(of: url) else {
            return nil
        }
        let values: URLResourceValues? = try? Self.values(of: url)
        guard values?.isDirectory != true else {
            return nil
        }
        let status: URLUbiquitousItemDownloadingStatus? = values?.ubiquitousItemDownloadingStatus
        // While a newer version is on its way, the size and the time are those of the old one.
        let version: FileVersion? = status == .downloaded ? nil : values.flatMap(Self.version)
        return FolderFile(
            place: place,
            kind: kind,
            version: version ?? .unknown,
            isHere: version != nil && status != .notDownloaded
        )
    }

    /// Returns the place of a file below the folder, or nothing for a hidden file and one outside of the folder.
    private func place(of url: URL) -> FilePlace? {
        let start: [String] = Self.names(of: root)
        let names: [String] = Self.names(of: url)
        let rest: [String] = .init(names.dropFirst(start.count))
        guard names.starts(with: start), !rest.contains(where: { name in name.hasPrefix(".") }) else {
            return nil
        }
        return FilePlace(path: rest.joined(separator: "/"))
    }
}
