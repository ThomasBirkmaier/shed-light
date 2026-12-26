import Foundation
import SongFolder

/// Hands out the files that the drummer puts into the folder of the app.
nonisolated protocol SongSource: Sendable {
    /// Asks for files that are not on the iPhone; they arrive later.
    func fetch(_ places: [FilePlace]) async

    /// Copies a file.
    ///
    /// - Parameters:
    ///   - file: The file in the version that the copy must have.
    ///   - folder: The folder for the copy, which need not exist yet.
    /// - Returns: The place of the copy, which has the name of the file.
    /// - Throws: `FolderError.changed` if the file has another version now, or the error of the system.
    func copy(_ file: FolderFile, into folder: URL) async throws -> URL
}
