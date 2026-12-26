public import struct Foundation.UUID

/// The songs of a performance in the order in which the band plays them.
///
/// They can come from different albums.
public struct Gig: Hashable, Identifiable, Codable, Sendable {
    /// Tells the performance from the others.
    public let id: UUID

    /// The name of the performance.
    public internal(set) var name: String

    /// The songs of the performance in their order, each one once.
    public internal(set) var songs: [LibrarySong.ID]
}
