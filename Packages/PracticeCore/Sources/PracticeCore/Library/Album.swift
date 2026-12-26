public import struct Foundation.UUID

/// Songs that belong together, in the order of the album.
///
/// A song belongs to one album at most.
public struct Album: Hashable, Identifiable, Codable, Sendable {
    /// Tells the album from the others.
    public let id: UUID

    /// The name of the album.
    public internal(set) var name: String

    /// The songs of the album in their order.
    public internal(set) var songs: [LibrarySong.ID]
}
