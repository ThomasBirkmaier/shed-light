/// A row in the style with the path of the hands.
///
/// One line runs from hit to hit as long as the hands stay on the snare and the toms, so a drummer sees the way
/// of a fill around the set. Where the hands touch a cymbal, the line stops. The feet stay on the ground.
struct HandPathPicture: LanePicture {
    /// How far a sounding mark grows, in points.
    private enum Metrics {
        /// The white ring around a sounding mark.
        static let ring: Double = 4.2
        /// The dark gap between the ring and the mark.
        static let gap: Double = 1.9
    }

    /// The width at the left of a row that holds the names of the drums and half of a mark on the first beat.
    static let margin: Double = 64

    let playedOpacity: Double = 0.45
    let geometry: RowGeometry
    let ground: RowGround

    /// The marks of the hits.
    private let marks: HandPathMarks
    /// The line between the hits.
    private let line: HandPathLine

    var strokes: [Mark] {
        marks.feet + line.marks + geometry.row.ownNotes.flatMap { note in marks.mark(of: note) }
    }

    /// Prepares a row for drawing.
    init(row: Row) {
        geometry = RowGeometry(row: row, margin: Self.margin)
        ground = RowGround(geometry: geometry, beats: row.beats, division: .lines)
        marks = HandPathMarks(geometry: geometry)
        line = HandPathLine(geometry: geometry)
    }

    func soundingHits(at position: Double) -> [Mark] {
        let sounding = geometry.row.ownNotes.filter { note in
            note.sounds(for: min(1, marks.way(from: note)), at: position)
        }
        // Layer by layer, so that the ring of a mark does not cover another one that sounds at the same time.
        return sounding.flatMap { marks.mark(of: $0, growth: Metrics.ring, tint: Palette.hit) }
            + sounding.flatMap { marks.mark(of: $0, growth: Metrics.gap, tint: Palette.stage) }
            + sounding.flatMap(marks.mark)
    }
}
