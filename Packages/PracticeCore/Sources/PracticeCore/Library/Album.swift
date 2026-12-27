public import struct Foundation.UUID

/// Songs that belong together, in the order of the album.
///
/// A song belongs to one album at most.
public struct Album: Hashable, Identifiable, Codable, Sendable {
    /// Tells the album from the others.
    public let id: UUID

    /// The name of the album.
    public internal(set) var name: String

    /// The artist of the album itself, or nothing if it has the one of its songs or none.
    public internal(set) var artist: String?

    /// Names the picture that the drummer gave the album, or nothing.
    public internal(set) var picture: UUID?

    /// The songs of the album in their order.
    public internal(set) var songs: [LibrarySong.ID]
}
