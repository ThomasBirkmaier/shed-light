import Foundation

/// A file that a drummer hands to the app.
nonisolated struct ImportFile: Hashable, Sendable {
    /// What the app can do with a file.
    enum Kind {
        case audio
        case drumMap
        case midi
    }

    /// The place of the file.
    let url: URL
    /// What the app can do with the file.
    let kind: Kind
    /// The name of the folder that the file came in, or nothing if the drummer chose the file itself.
    let album: String?

    /// The name without the extension.
    var name: String { url.deletingPathExtension().lastPathComponent }

    /// Tells whether another file is a later version of this one.
    func isEarlierVersion(of other: Self) -> Bool {
        kind == other.kind && album == other.album && name.lowercased() == other.name.lowercased()
    }
}
