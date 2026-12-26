/// The hits of a row as blocks, dots and cymbal signs.
struct BlocksHits {
    /// The measures of the marks, in points unless a comment says otherwise.
    private enum Metrics {
        static let radius: Double = 4
        /// How many times the radius fits into the width of a narrow mark.
        static let radiusParts: Double = 3
        /// The radius at a division inside of a block.
        static let divisionRadius: Double = 1
        static let divisionOpacity: Double = 0.34
        /// How far a division reaches under the marks at both of its sides.
        static let divisionOverlap: Double = 1
        /// How much narrower the last mark before a beat is, as a share of its width.
        static let beatGapShare: Double = 0.15
        static let largestBeatGap: Double = 3
        static let narrowestMark: Double = 3
        static let widestSingle: Double = 22
        /// The width of a single mark as a share of its height.
        static let singleShare: Double = 1.15
        static let pulseLineWidth: Double = 2
        static let pulseLineInset: Double = 3
        static let pulseLineOpacity: Double = 0.22
        /// The size of a diamond as a share of the height of a round mark.
        static let diamondShare: Double = 0.62
        static let standWidth: Double = 1.5
        static let standOpacity: Double = 0.3
        static let cymbalSizes: ClosedRange<Double> = 13...20
    }

    /// The figures on all lines but that of the cymbals.
    let figures: [BlocksFigure]
    /// The accent cymbals of the row.
    let cymbals: [Note]
    /// The places of the row.
    private let geometry: RowGeometry

    /// Every mark in the order in which it is drawn.
    var marks: [Mark] {
        let row = geometry.row
        let ownFigures = figures.filter { figure in
            figure.notes.first.map { row.contains($0.position) } ?? false
        }
        return BlocksHandLines(geometry: geometry, hits: self).marks
            + stands
            + ownFigures.flatMap(marks)
            + cymbals.map { cymbal($0, growth: 0).mark(tint: Palette.cymbals.tint, growth: 0) }
    }

    /// The thin stands that tie an accent cymbal to the drum that is hit with it.
    private var stands: [Mark] {
        cymbals.compactMap { cymbal in
            let tops = figures.compactMap { figure in
                let isHit = figure.notes.contains { $0.position.isTogether(with: cymbal.position) }
                return isHit && !figure.lane.isQuiet ? top(of: figure.lane) : nil
            }
            guard let end = tops.min() else {
                return nil
            }
            let start = geometry.center(of: .cymbals) + cymbalHeight.half
            let stand = Box(
                x: geometry.markX(of: cymbal.position) + 1,
                y: start,
                width: Metrics.standWidth,
                height: max(0, end - start - 1)
            )
            return .fill(.box(stand), Palette.cymbals.tint.opacity(Metrics.standOpacity))
        }
    }

    /// The height of a cymbal sign.
    private var cymbalHeight: Double {
        (geometry.markHeight(of: .cymbals) + 1).clamped(to: Metrics.cymbalSizes)
    }

    /// Finds the figures of a row.
    init(geometry: RowGeometry) {
        self.geometry = geometry
        let row = geometry.row
        let notesByLane = Dictionary(grouping: row.notes) { Lane($0.drum) }
        figures = Lane.upwards.filter { $0 != .cymbals }.flatMap { lane in
            BlocksFigure.figures(on: lane, notes: notesByLane[lane] ?? [], measures: row.measures)
        }
        cymbals = row.ownNotes.filter(\.drum.isAccent)
    }

    /// The width of each mark of a figure.
    func width(of figure: BlocksFigure) -> Double {
        let room = figure.step * geometry.row.scale - geometry.gap
        let height = geometry.markHeight(of: figure.lane)
        if figure.kind == .block {
            return room
        }
        if figure.lane.isQuiet {
            return height
        }
        let single = min(height * Metrics.singleShare, Metrics.widestSingle)
        return max(Metrics.narrowestMark, min(room, single))
    }

    /// The sign of an accent cymbal, larger than usual by a growth in points.
    func cymbal(_ note: Note, growth: Double) -> CymbalSign {
        CymbalSign(note, among: cymbals, height: cymbalHeight + growth, center: geometry.center(of: .cymbals))
            .moved(by: geometry.markX(of: note.position) - (growth > 0 ? 1 : 0))
    }

    /// The upper edge of the loud marks on a line.
    private func top(of lane: Lane) -> Double {
        geometry.center(of: lane) - geometry.markHeight(of: lane).half
    }

    /// The marks of one figure.
    private func marks(of figure: BlocksFigure) -> [Mark] {
        let tint = figure.isCarpet ? Palette.carpet.tint : figure.lane.tint
        guard figure.lane.isQuiet else {
            return figure.notes.indices.flatMap { drumMarks(at: $0, of: figure, tint: tint) }
        }
        let dots = figure.notes.map { quietMark(at: $0.position, on: figure.lane, tint: tint) }
        return pulseLine(of: figure, tint: tint) + dots
    }

    /// The line that joins the marks of a steady pulse.
    private func pulseLine(of figure: BlocksFigure, tint: Tint) -> [Mark] {
        guard figure.kind == .pulse, let first = figure.notes.first, let last = figure.notes.last else {
            return []
        }
        let line = Box(
            x: geometry.markX(of: first.position) + Metrics.pulseLineInset,
            y: geometry.center(of: figure.lane) - Metrics.pulseLineWidth.half,
            width: (last.position - first.position) * geometry.row.scale,
            height: Metrics.pulseLineWidth
        )
        return [.fill(.box(line), tint.opacity(Metrics.pulseLineOpacity))]
    }

    /// The small mark of a hit on a quiet line: a diamond for the ride, a dot for the others.
    private func quietMark(at position: Double, on lane: Lane, tint: Tint) -> Mark {
        let left = geometry.markX(of: position)
        let center = geometry.center(of: lane)
        let height = geometry.markHeight(of: lane)
        guard lane == .ride else {
            let box = Box(x: left, y: center - height.half, width: height, height: height)
            return .fill(.ellipse(box), tint)
        }
        let reach = height * Metrics.diamondShare
        let corners = [
            Point(x: left, y: center),
            Point(x: left + reach, y: center - reach),
            Point(x: left + reach + reach, y: center),
            Point(x: left + reach, y: center + reach)
        ]
        return .fill(.line(corners, isClosed: true), tint)
    }

    /// The mark of a hit on a drum, and the division that ties it to the next one of its block.
    private func drumMarks(at index: Int, of figure: BlocksFigure, tint: Tint) -> [Mark] {
        let note = figure.notes[index]
        let isBlock = figure.kind == .block
        let isLast = index + 1 == figure.notes.count
        let isTiedBack = isBlock && index > 0 && !isPulse(note.position)
        let isTiedOn = isBlock && !isLast && !isPulse(note.position + figure.step)

        let fullWidth = width(of: figure)
        let endsAtBeat = isBlock && !isLast && !isTiedOn
        let beatGap = endsAtBeat ? min(Metrics.largestBeatGap, fullWidth * Metrics.beatGapShare) : 0
        let height = geometry.markHeight(of: figure.lane) * note.loudness.heightShare
        let box = Box(
            x: geometry.markX(of: note.position),
            y: geometry.center(of: figure.lane) - height.half,
            width: fullWidth - beatGap,
            height: height
        )
        let radius = min(Metrics.radius, fullWidth / Metrics.radiusParts, height.half)
        let mark = Mark.fill(
            .box(
                box,
                leftRadius: isTiedBack ? Metrics.divisionRadius : radius,
                rightRadius: isTiedOn ? Metrics.divisionRadius : radius
            ),
            tint
        )
        guard isTiedOn else {
            return [mark]
        }
        let division = Box(
            x: box.x + box.width - Metrics.divisionOverlap,
            y: box.y,
            width: geometry.gap + Metrics.divisionOverlap + Metrics.divisionOverlap,
            height: height
        )
        return [.fill(.box(division), tint.opacity(Metrics.divisionOpacity)), mark]
    }

    /// Whether a time is one that a drummer counts, so that a block is divided there.
    private func isPulse(_ position: Double) -> Bool {
        geometry.row.measures.contains { $0.hasPulse(at: position) }
    }
}
