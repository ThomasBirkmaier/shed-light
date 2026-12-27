import Foundation

nonisolated extension URL {
    /// The number of bytes in the file, or nothing if there is no file.
    var byteCount: Int? { (try? resourceValues(forKeys: [.fileSizeKey]))?.fileSize }

    /// Tells whether another file has the same content.
    func hasContent(of other: URL) -> Bool {
        FileManager.default.contentsEqual(
            atPath: path(percentEncoded: false),
            andPath: other.path(percentEncoded: false)
        )
    }
}
