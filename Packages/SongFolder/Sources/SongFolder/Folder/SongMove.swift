public import struct Foundation.UUID

/// A song whose files the drummer has put into the folder of another album.
public struct SongMove: Hashable, Sendable {
    /// The song.
    public let song: UUID
    /// The names of the albums in whose folders the files stood before, with nothing for the top.
    ///
    /// These are several while the drummer moves one file after the other. A song that is in none of these albums got
    /// its album from the drummer and stays there.
    public let oldAlbums: Set<String?>
    /// The name of the album now, or nothing if the files stand at the top.
    public let newAlbum: String?
}
