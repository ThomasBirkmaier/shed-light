import Foundation

/// A folder for the files of one test, which disappears with the test.
final class WorkFolder {
    /// The place of the folder.
    let url: URL = .temporaryDirectory.appending(
        path: "ShedLight tests \(UUID().uuidString)",
        directoryHint: .isDirectory
    )

    /// Creates the folder.
    init() throws {
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    /// Writes a file and returns its place.
    @discardableResult
    func write(_ bytes: [UInt8], to name: String) throws -> URL {
        let file: URL = url.appending(path: name)
        try FileManager.default.createDirectory(
            at: file.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try Data(bytes).write(to: file)
        return file
    }

    deinit {
        try? FileManager.default.removeItem(at: url)
    }
}
