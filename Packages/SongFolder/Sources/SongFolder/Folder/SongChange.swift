public import struct Foundation.UUID

/// New files of one song, which come into the library together.
public struct SongChange: Hashable, Sendable {
    /// The song that gets a new version, or nothing for a new song.
    public let song: UUID?
    /// The name of the song as its files write it.
    public let name: String
    /// The name of the album that the files stand for, or nothing for a single song.
    public let album: String?
    /// The new files by what they are for the song; what is missing stays as it is.
    public let files: [SongPart: FolderFile]

    /// The first path of the files, which gives several changes their order.
    var firstPath: String { files.values.map(\.place.path).min() ?? "" }
    /// Tells whether all files are on the iPhone.
    var isHere: Bool { files.values.allSatisfy(\.isHere) }
}
