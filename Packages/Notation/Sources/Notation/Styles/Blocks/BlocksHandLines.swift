/// The thin lines that show where the hands go when they change the drum.
struct BlocksHandLines {
    /// The measures of the lines, in points unless a comment says otherwise.
    private enum Metrics {
        /// The width of a line at most, and as a share of a sixteenth note while many bars stand close together.
        static let width: Double = 2
        static let widthShare: Double = 0.5
        static let opacity: Double = 0.42
        /// The width of a sixteenth note from which the lines begin to show, and that from which they show in full.
        static let faintStep: Double = 0.4
        static let fullStep: Double = 2.4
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
        let share = geometry.share(from: Metrics.faintStep, to: Metrics.fullStep)
        guard share > 0 else {
            return []
        }
        let strokes = handHits
        let ways = zip(strokes, strokes.dropFirst()).filter { hit, next in
            // The last hit of a running row leads to the first one of the next row.
            geometry.row.contains(hit.position)
                && hit.lane != next.lane
                && Self.isWay(
                    from: hit.position,
                    to: next.position,
                    among: geometry.row.notes.between(hit.position - 1, next.position + 1)
                )
        }
        let width = min(Metrics.width, geometry.row.scale * Metrics.widthShare)
        return ways.map { hit, next in
            let course = [
                Point(x: hit.right - Metrics.overlap, y: geometry.center(of: hit.lane)),
                Point(x: next.left + Metrics.overlap, y: geometry.center(of: next.lane))
            ]
            let tint = Palette.snare.opacity(Metrics.opacity * share)
            return .stroke(.line(course, isClosed: false), tint, width: width)
        }
    }

    /// The hits of the hands, in the order of their time.
    private var handHits: [HandHit] {
        hits.figures.flatMap { figure in
            let width = hits.width(of: figure)
            let strokes = figure.notes.filter { $0.drum.isSkin && geometry.row.isJoined($0.position) }
            return strokes.map { note in
                let left = geometry.markX(of: note.position)
                return HandHit(position: note.position, lane: figure.lane, left: left, right: left + width)
            }
        }
        .sorted { $0.position < $1.position }
    }

    /// Whether the hands go straight from one hit on a skin to the next one.
    ///
    /// They do not if they rest in between or play a cymbal or another quiet line.
    ///
    /// - Parameters:
    ///   - start: The time of the first hit.
    ///   - end: The time of the next hit.
    ///   - notes: The hits around both.
    /// - Returns: Whether a line leads from the one to the other.
    static func isWay(from start: Double, to end: Double, among notes: some Sequence<Note>) -> Bool {
        Metrics.steps.contains(end - start)
            && !notes.contains { note in
                (note.drum.isAccent || Lane(note.drum).isQuiet) && !note.drum.isFoot
                    && note.position > start - Metrics.cymbalReach
                    && note.position < end + Metrics.cymbalReach
            }
    }
}
