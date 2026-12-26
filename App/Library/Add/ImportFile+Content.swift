import Foundation
import SongFolder

extension ImportFile {
    /// Tells whether another file is a copy of this one.
    func hasSameContent(as other: Self) -> Bool {
        FileManager.default.contentsEqual(
            atPath: url.path(percentEncoded: false),
            andPath: other.url.path(percentEncoded: false)
        )
    }
}
