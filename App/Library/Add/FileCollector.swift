import Foundation

/// Copies files that a drummer hands over into a folder of the app, because the app may read them only for a moment.
nonisolated struct FileCollector: Sendable {
    /// What came out of some files.
    struct Harvest: Sendable {
        /// The copies of the files that the app can use.
        var files: [ImportFile] = []
        /// The files that the app could not read.
        var failures: [Failure] = []
    }

    /// A file that the app could not read.
    struct Failure: Sendable {
        /// The name of the file.
        let name: String
        /// The reason.
        let error: any Error
    }

    /// The folder for the copies.
    let folder: URL
    /// The folder in which the system leaves files from other apps for good.
    var inbox: URL = .documentsDirectory.appending(path: "Inbox", directoryHint: .isDirectory)

    /// Copies the files that the app can use, also those within folders.
    ///
    /// - Parameter urls: The places of files and folders.
    /// - Returns: The copies; files of a kind that the app cannot use are missing.
    @concurrent
    func collect(_ urls: [URL]) async -> Harvest {
        var harvest: Harvest = .init()
        for url: URL in urls {
            let isGranted: Bool = url.startAccessingSecurityScopedResource()
            defer {
                if isGranted {
                    url.stopAccessingSecurityScopedResource()
                }
            }
            if url.hasDirectoryPath {
                takeFolder(url, into: &harvest)
            } else {
                take(url, album: nil, into: &harvest)
            }
        }
        return harvest
    }

    /// Copies the files of a folder.
    private func takeFolder(_ url: URL, into harvest: inout Harvest) {
        do {
            let content: [URL] = try FileManager.default.contentsOfDirectory(
                at: url,
                includingPropertiesForKeys: nil,
                options: .skipsHiddenFiles
            )
            for file: URL in content {
                take(file, album: url.lastPathComponent, into: &harvest)
            }
        } catch {
            harvest.failures += [Failure(name: url.lastPathComponent, error: error)]
        }
    }

    /// Copies a file, so that a bad one does not keep the others away.
    private func take(_ file: URL, album: String?, into harvest: inout Harvest) {
        guard let kind: ImportFile.Kind = .init(file) else {
            return
        }
        do {
            harvest.files += [ImportFile(url: try copy(file), kind: kind, album: album)]
        } catch {
            harvest.failures += [Failure(name: file.lastPathComponent, error: error)]
        }
    }

    /// Copies a file into a folder of its own.
    private func copy(_ file: URL) throws -> URL {
        let place: URL = folder.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        let copy: URL = place.appending(path: file.lastPathComponent)
        try FileManager.default.createDirectory(at: place, withIntermediateDirectories: true)
        // A file in iCloud Drive comes from the network first.
        var problem: NSError?
        var result: Result<Void, any Error> = .success(())
        unsafe NSFileCoordinator().coordinate(readingItemAt: file, error: &problem) { source in
            result = Result { try FileManager.default.copyItem(at: source, to: copy) }
        }
        if let problem: NSError {
            throw problem
        }
        try result.get()
        if file.deletingLastPathComponent().resolvingSymlinksInPath() == inbox.resolvingSymlinksInPath() {
            // The copy is there, so a file that stays only takes some room.
            try? FileManager.default.removeItem(at: file)
        }
        return copy
    }
}
