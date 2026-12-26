/// Tells a place that is worth practising from the others of its song.
///
/// It depends only on the musical place, so it stays the same when a song is exported again.
public struct SpotID: Hashable, Codable, Sendable {
    /// The kind of the place.
    public let kind: SpotKind

    /// The start of the place.
    public let start: Position

    /// The end of a loop that the drummer chose; the other kinds are told apart by their start alone.
    public let loopEnd: Position?

    /// Creates the identity of a place.
    init(kind: SpotKind, range: PositionRange) {
        self.kind = kind
        start = range.lowerBound
        loopEnd = kind == .loop ? range.upperBound : nil
    }
}
