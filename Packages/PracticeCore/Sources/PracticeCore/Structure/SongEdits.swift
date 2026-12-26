/// What the drummer changed about the parts that the app derived from a score.
///
/// Every change belongs to a musical place, so it survives a new export of the song.
public struct SongEdits: Hashable, Codable, Sendable {
    /// No change.
    public static let unchanged: Self = .init(
        loops: [],
        removedSpots: [],
        addedMarkers: [],
        removedMarkers: []
    )

    /// The loops that the drummer added.
    public var loops: [PositionRange]

    /// The fills and transitions that the drummer took out of the list.
    public var removedSpots: Set<SpotID>

    /// The section starts that the drummer added or renamed.
    public var addedMarkers: [Marker]

    /// The starts of the sections that the drummer joined to the section before.
    public var removedMarkers: Set<Position>

    /// Creates a set of changes.
    public init(
        loops: [PositionRange],
        removedSpots: Set<SpotID>,
        addedMarkers: [Marker],
        removedMarkers: Set<Position>
    ) {
        self.loops = loops
        self.removedSpots = removedSpots
        self.addedMarkers = addedMarkers
        self.removedMarkers = removedMarkers
    }
}
