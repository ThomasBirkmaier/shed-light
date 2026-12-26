/// The place where a section starts and the name that the markers there give it.
struct SectionStart: Hashable {
    private static let nameSeparator: String = " / "

    /// The bar line at which the section starts.
    let position: Position

    /// The name of the section, or nothing if no marker names it.
    let name: String?

    /// Returns the section starts of a song in their order; the first one is at the start of the song.
    ///
    /// Each marker counts at the nearest bar line. A marker of the drummer replaces those of the file there.
    static func all(markers: [Marker], edits: SongEdits, grid: BarGrid, end: Position) -> [Self] {
        func byBarLine(_ markers: [Marker]) -> [Position: [Marker]] {
            Dictionary(grouping: markers) { marker in
                BarGrid.nearestBarLine(to: marker.position, in: grid.bars)
            }
        }
        let kept: [Position: [Marker]] = byBarLine(markers).filter { entry in
            !edits.removedMarkers.contains(entry.key)
        }
        var places: [Position: [Marker]] = kept.merging(byBarLine(edits.addedMarkers)) { _, added in
            added.suffix(1)
        }
        places[.zero] = places[.zero] ?? []
        return places.filter { entry in entry.key < end || entry.key == .zero }
            .sorted { first, second in first.key < second.key }
            .map { entry in Self(position: entry.key, name: Self.name(of: entry.value)) }
    }

    /// Returns the different names of the given markers in one text.
    private static func name(of markers: [Marker]) -> String? {
        var names: [String] = []
        for other: String in markers.map(\.name) where !other.isEmpty && !names.contains(other) {
            names.append(other)
        }
        return names.isEmpty ? nil : names.joined(separator: Self.nameSeparator)
    }
}
