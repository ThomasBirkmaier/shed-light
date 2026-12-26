public import struct Foundation.URL

/// A file that a drummer hands to the app.
public struct ImportFile: Hashable, Sendable {
    /// What the app can do with a file.
    public enum Kind: Sendable {
        /// A recording of the band or of the drums.
        case audio
        /// A file that says which drum each key plays.
        case drumMap
        /// The notes, the tempo and the sections of a song.
        case midi
    }

    /// The place of the file.
    public let url: URL
    /// What the app can do with the file.
    public let kind: Kind
    /// The name of the folder that the file came in, or nothing if the drummer chose the file itself.
    public let album: String?
    /// The part of the song that the drummer chose for the file, or nothing as long as its name decides.
    public var chosenPart: RecordingPart?

    /// The part of the song that the file holds, or nothing if nobody said it.
    public var part: RecordingPart? { chosenPart ?? PartName(name).part }
    /// The name without the extension.
    public var name: String { url.deletingPathExtension().lastPathComponent }

    /// The name of the song that the file belongs to.
    public var songTitle: String {
        let title: String = PartName(name).title
        return title.isEmpty ? name : title
    }

    /// Takes a file whose name decides which part of the song it holds.
    ///
    /// - Parameters:
    ///   - url: The place of the file.
    ///   - kind: What the app can do with the file.
    ///   - album: The name of the folder that the file came in, or nothing.
    public init(url: URL, kind: Kind, album: String?) {
        self.url = url
        self.kind = kind
        self.album = album
    }

    /// Tells whether another file is a later version of this one.
    public func isEarlierVersion(of other: Self) -> Bool {
        kind == other.kind && album == other.album && name.lowercased() == other.name.lowercased()
    }
}
