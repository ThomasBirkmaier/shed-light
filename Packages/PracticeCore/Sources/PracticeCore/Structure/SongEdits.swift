/// What the drummer changed about the parts that the app derived from a score.
///
/// Every change belongs to a musical place, so it survives a new export of the song.
public struct SongEdits: Hashable, Codable, Sendable {
    /// A place that the drummer took out of the list, as every version stored it.
    private struct RemovedPlace: Decodable {
        /// The kind of the place, if the version knew other places than fills.
        let kind: String?

        let start: Position
    }

    /// No change.
    public static let unchanged: Self = .init(removedSpots: [], addedMarkers: [], removedMarkers: [])

    /// The fills that the drummer took out of the list.
    public var removedSpots: Set<SpotID>

    /// The section starts that the drummer added or renamed.
    public var addedMarkers: [Marker]

    /// The starts of the sections that the drummer joined to the section before.
    public var removedMarkers: Set<Position>

    /// Creates a set of changes.
    public init(removedSpots: Set<SpotID>, addedMarkers: [Marker], removedMarkers: Set<Position>) {
        self.removedSpots = removedSpots
        self.addedMarkers = addedMarkers
        self.removedMarkers = removedMarkers
    }

    /// Reads stored changes; of the places that the drummer took out of the list, only the fills still exist.
    public init(from decoder: any Decoder) throws {
        let container: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        let removed: [RemovedPlace] = try container.decode([RemovedPlace].self, forKey: .removedSpots)
        self.init(
            removedSpots: Set(
                removed.filter { place in (place.kind ?? "fill") == "fill" }
                    .map { place in SpotID(start: place.start) }
            ),
            addedMarkers: try container.decode([Marker].self, forKey: .addedMarkers),
            removedMarkers: try container.decode(Set<Position>.self, forKey: .removedMarkers)
        )
    }

    /// Returns the changes at other places; those without a new place are gone.
    func moved(to newPlace: (Position) -> Position?) -> Self { moved(spotsTo: newPlace, markersTo: newPlace) }

    /// Returns the changes with the fills and the section starts at other places; those without a new one are gone.
    func moved(
        spotsTo newSpot: (Position) -> Position?,
        markersTo newMarker: (Position) -> Position?
    ) -> Self {
        Self(
            removedSpots: Set(
                removedSpots.compactMap { spot in newSpot(spot.start).map(SpotID.init(start:)) }
            ),
            addedMarkers: addedMarkers.compactMap { marker in
                newMarker(marker.position).map { place in Marker(position: place, name: marker.name) }
            },
            removedMarkers: Set(removedMarkers.compactMap(newMarker))
        )
    }
}
