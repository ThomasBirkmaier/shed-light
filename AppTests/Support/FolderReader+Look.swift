import Foundation

@testable import ShedLight

extension FolderReader {
    /// Looks into the folder as iCloud does, without iCloud.
    func look() async throws -> FolderLook {
        let paths: [String] = try FileManager.default.subpathsOfDirectory(
            atPath: root.path(percentEncoded: false)
        )
        let places: [URL] = paths.map { path in root.appending(path: path) }
        return FolderLook(files: await files(at: places), source: self)
    }
}
