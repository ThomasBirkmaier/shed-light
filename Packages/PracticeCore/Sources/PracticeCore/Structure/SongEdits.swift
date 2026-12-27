/// What the drummer changed about the sections that the app derived from a score.
///
/// Every change belongs to a musical place, so it survives a new export of the song.
public struct SongEdits: Hashable, Codable, Sendable {
    /// No change.
    public static let unchanged: Self = .init(addedMarkers: [], removedMarkers: [])

    /// The section starts that the drummer added or renamed.
    public var addedMarkers: [Marker]

    /// The starts of the sections that the drummer joined to the section before.
    public var removedMarkers: Set<Position>

    /// Creates a set of changes.
    public init(addedMarkers: [Marker], removedMarkers: Set<Position>) {
        self.addedMarkers = addedMarkers
        self.removedMarkers = removedMarkers
    }

    /// Returns the changes at other places; those without a new place are gone.
    func moved(to newPlace: (Position) -> Position?) -> Self {
        Self(
            addedMarkers: addedMarkers.compactMap { marker in
                newPlace(marker.position).map { place in Marker(position: place, name: marker.name) }
            },
            removedMarkers: Set(removedMarkers.compactMap(newPlace))
        )
    }
}
