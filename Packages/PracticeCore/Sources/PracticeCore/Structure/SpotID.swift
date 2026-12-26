/// Tells a fill from the others of its song.
///
/// It depends only on the musical place, so it stays the same when a song is exported again.
public struct SpotID: Hashable, Codable, Sendable {
    /// The start of the fill.
    public let start: Position
}
