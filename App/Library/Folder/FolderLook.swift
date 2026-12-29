import Foundation
import SongFolder

/// The content of the folder of the app at one moment.
struct FolderLook {
    /// All files that the app can use.
    let files: [FolderFile]
    /// Hands out the files.
    let source: any SongSource

    /// Finds the newest drum map in the innermost folder around some files.
    ///
    /// - Parameters:
    ///   - folders: The names of the folders in which the files stand.
    ///   - memory: What the library took, which knows the drum maps that the app cannot read.
    /// - Returns: The drum map, or nothing if only one at the top holds for the files.
    func drumMap(around folders: [String], for memory: FolderMemory) -> FolderFile? {
        files.filter { file in
            file.kind == .drumMap && !file.place.folders.isEmpty
                && folders.starts(with: file.place.folders) && !memory.refuses(file)
        }
        .max { first, second in
            (first.place.folders.count, first.version.second)
                < (second.place.folders.count, second.version.second)
        }
    }

    /// Lets some work use copies of files, which exist only as long as it runs.
    ///
    /// - Parameters:
    ///   - originals: The files.
    ///   - use: Takes the places of the copies in the order of the files.
    /// - Returns: What `use` returns.
    /// - Throws: The error of `use`, or of the source if it cannot copy a file.
    func withCopies<Outcome>(
        of originals: [FolderFile],
        _ use: ([URL]) async throws -> Outcome
    ) async throws -> Outcome {
        let temporary: URL = .temporaryDirectory
        let folder: URL = temporary.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: folder) }
        var copies: [URL] = []
        for (index, file): (Int, FolderFile) in originals.enumerated() {
            // The band and the drums can have the same name in two folders.
            copies.append(try await source.copy(file, into: folder.appending(path: "\(index)")))
        }
        return try await use(copies)
    }
}
