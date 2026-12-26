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
    /// The part of the song that the drummer chose for the file, or nothing as long as its name decides.
    var chosenPart: RecordingPart?

    /// The part of the song that the file holds, or nothing if nobody said it.
    var part: RecordingPart? { chosenPart ?? PartName(name).part }
    /// The name without the extension.
    var name: String { url.deletingPathExtension().lastPathComponent }

    /// The name of the song that the file belongs to.
    var songTitle: String {
        let title: String = PartName(name).title
        return title.isEmpty ? name : title
    }

    /// Tells whether another file is a later version of this one.
    func isEarlierVersion(of other: Self) -> Bool {
        kind == other.kind && album == other.album && name.lowercased() == other.name.lowercased()
    }
}
