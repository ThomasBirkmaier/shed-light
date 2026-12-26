/// The thin lines that show where the hands go when they change the drum.
struct BlocksHandLines {
    /// The measures of the lines, in points unless a comment says otherwise.
    private enum Metrics {
        static let width: Double = 2
        static let opacity: Double = 0.42
        /// How far a line reaches under the marks at both of its ends.
        static let overlap: Double = 1
        /// The shortest and the longest time in sixteenth notes in which a line runs.
        static let steps: ClosedRange<Double> = 0.05...BlocksFigure.longestBlockStep
        /// How far around two hits a cymbal cuts the line between them, in sixteenth notes.
        static let cymbalReach: Double = 0.02
    }

    /// One hit of the hands on a drum with the edges of its mark.
    private struct HandHit {
        let position: Double
        let lane: Lane
        let left: Double
        let right: Double
    }

    /// The places of the row.
    let geometry: RowGeometry
    /// The hits of the row.
    let hits: BlocksHits

    /// The lines in the order of their time.
    ///
    /// No line runs through a rest or past a cymbal, because the hand is not on its way then.
    var marks: [Mark] {
        let strokes = handHits
        let ways = zip(strokes, strokes.dropFirst()).filter { hit, next in
            hit.lane != next.lane
                && Metrics.steps.contains(next.position - hit.position)
                && !isCymbalHit(from: hit.position, through: next.position)
        }
        return ways.map { hit, next in
            let course = [
                Point(x: hit.right - Metrics.overlap, y: geometry.center(of: hit.lane)),
                Point(x: next.left + Metrics.overlap, y: geometry.center(of: next.lane))
            ]
            let tint = Palette.snare.tint.opacity(Metrics.opacity)
            return .stroke(.line(course, isClosed: false), tint, width: Metrics.width)
        }
    }

    /// The hits of the hands in the row, in the order of their time.
    private var handHits: [HandHit] {
        hits.figures.flatMap { figure in
            let width = hits.width(of: figure)
            let strokes = figure.notes.filter { $0.drum.isSkin && geometry.row.contains($0.position) }
            return strokes.map { note in
                let left = geometry.markX(of: note.position)
                return HandHit(position: note.position, lane: figure.lane, left: left, right: left + width)
            }
        }
        .sorted { $0.position < $1.position }
    }

    /// Whether a hand hits a cymbal or another quiet line between two times.
    private func isCymbalHit(from start: Double, through end: Double) -> Bool {
        geometry.row.notes.contains { note in
            (note.drum.isAccent || Lane(note.drum).isQuiet)
                && note.position > start - Metrics.cymbalReach
                && note.position < end + Metrics.cymbalReach
        }
    }
}
