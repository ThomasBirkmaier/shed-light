/// A row in the style with blocks.
///
/// Hits that follow each other evenly on one drum form a block that is divided at every beat, so a
/// drummer reads "four snare, four tom" instead of eight single notes. The left edge of a mark is the
/// exact time of the hit, so what sounds together stands in one line.
struct BlocksPicture: LanePicture {
    /// The measures of what moves, in points.
    private enum Metrics {
        static let drumGrowth: Double = 7
        static let quietGrowth: Double = 5
        static let cymbalGrowth: Double = 1.5
        /// How far a sounding mark grows to the left.
        static let leftGrowth: Double = 1.5
        static let radius: Double = 5
    }

    /// The width at the left of a row that holds the names of the drums; marks start at the time of their hit.
    static let margin: Double = RowGeometry.nameWidth

    let playedOpacity: Double = 0.38

    /// The places of the row.
    let geometry: RowGeometry
    /// The ground of the row.
    let ground: RowGround
    /// The hits of the row.
    private let hands: BlocksHits

    var strokes: [Mark] {
        hands.marks
    }

    /// Prepares a row for drawing.
    ///
    /// - Parameters:
    ///   - row: The row.
    ///   - margin: The distance of the first beat from the left edge of the row in points.
    init(row: Row, margin: Double) {
        geometry = RowGeometry(row: row, margin: margin)
        ground = RowGround(geometry: geometry, beats: row.beats, division: .lines)
        hands = BlocksHits(geometry: geometry)
    }

    func soundingHits(at position: Double) -> [Mark] {
        let cymbals = hands.cymbals.filter { cymbal in
            cymbal.sounds(for: min(1, cymbal.moment.wayOn), at: position)
        }
        return hands.figures.flatMap { soundingMarks(of: $0, at: position) }
            + cymbals.map { hands.soundingCymbal($0, growth: Metrics.cymbalGrowth) }
    }

    /// The marks of a figure that sound at a time, white and a little larger.
    private func soundingMarks(of figure: BlocksFigure, at position: Double) -> [Mark] {
        let isQuiet = figure.lane.isQuiet
        let growth = isQuiet ? Metrics.quietGrowth : Metrics.drumGrowth
        let height = geometry.markHeight(of: figure.lane) + growth
        let width = isQuiet ? height : hands.width(of: figure) + Metrics.leftGrowth + Metrics.leftGrowth
        let sounding = figure.notes.filter { note in
            geometry.row.contains(note.position)
                && note.sounds(for: min(1, figure.step), at: position)
        }
        return sounding.flatMap { note in
            let box = Box(
                x: geometry.markX(of: note.position) - Metrics.leftGrowth,
                y: geometry.center(of: figure.lane) - height.half,
                width: width,
                height: height
            )
            guard note.drum != .rideBell else {
                // The corners of a bell would stand out of a round mark.
                return QuietSign(drum: note.drum, inPlaceOf: box).marks(tint: Palette.hit)
            }
            let radius = isQuiet ? height.half : min(Metrics.radius, width.half)
            return [.fill(.box(box, radius: radius), Palette.hit)]
        }
    }
}
