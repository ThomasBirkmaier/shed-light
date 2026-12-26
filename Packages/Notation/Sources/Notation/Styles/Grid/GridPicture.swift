/// A row in the style with a grid.
///
/// Every hit is a block of its own. The hands, the foot and the metal have a color each, and nothing but the hit that
/// sounds is white. The fields of the beats take the place of lines, so nothing stands between the hits.
struct GridPicture: LanePicture {
    /// The width at the left of a row that holds the names of the drums; blocks start at the time of their hit.
    static let margin: Double = 62

    let playedOpacity: Double = 0.4
    let geometry: RowGeometry
    let ground: RowGround

    /// The blocks of the hits.
    private let blocks: GridBlocks

    /// Prepares a row for drawing.
    init(row: Row) {
        geometry = RowGeometry(row: row, margin: Self.margin)
        ground = RowGround(
            geometry: geometry,
            beats: row.beats,
            division: .fields,
            nameTint: GridBlocks.tint
        )
        blocks = GridBlocks(geometry: geometry)
    }

    func hits() -> [Mark] {
        geometry.row.ownNotes.flatMap(blocks.marks)
    }

    func soundingHits(at position: Double) -> [Mark] {
        geometry.row.ownNotes.filter { note in note.sounds(for: min(1, blocks.length(of: note)), at: position)
        }
        .map(blocks.soundingMark)
    }
}
