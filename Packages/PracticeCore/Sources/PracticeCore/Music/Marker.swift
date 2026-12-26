/// A named place in a song at which a section starts.
public struct Marker: Hashable, Codable, Sendable {
    /// The place that the marker names.
    public let position: Position

    /// The name of the section that starts there; it can be empty.
    public let name: String

    /// Creates a marker.
    public init(position: Position, name: String) {
        self.position = position
        self.name = name
    }
}
