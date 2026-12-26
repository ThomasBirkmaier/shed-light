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
        /// The width of a sixteenth note from which the stands begin to show, and that from which they show in full.
        static let faintStep: Double = 0.45
        static let fullStep: Double = 3.45
        static let cymbalSizes: ClosedRange<Double> = 13...20
        /// The narrowest block, dot and cymbal while many bars stand close together.
        static let narrowestBlock: Double = 0.5
        static let narrowestDot: Double = 0.8
        static let narrowestCymbal: Double = 1.4
        /// The part of the way to the next dot that a dot covers then.
        static let dotShare: Double = 0.6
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
            + cymbals.indices.map { index in
                cymbal(at: index) ?? cymbal(cymbals[index], growth: 0).mark(tint: Palette.cymbals, growth: 0)
            }
    }

    /// The thin stands that tie an accent cymbal to the drum that is hit with it.
    private var stands: [Mark] {
        let share = geometry.share(from: Metrics.faintStep, to: Metrics.fullStep)
        return cymbals.compactMap { cymbal in
            let tops = figures.compactMap { figure in
                let isHit = figure.notes.contains { $0.position.isTogether(with: cymbal.position) }
                return isHit && !figure.lane.isQuiet ? top(of: figure.lane) : nil
            }
            guard share > 0, let end = tops.min() else {
                return nil
            }
            let start = geometry.center(of: .cymbals) + cymbalHeight.half
            let stand = Box(
                x: geometry.markX(of: cymbal.position) + 1,
                y: start,
                width: Metrics.standWidth * geometry.roundShare,
                height: max(0, end - start - 1)
            )
            return .fill(.box(stand), Palette.cymbals.opacity(Metrics.standOpacity * share))
        }
    }

    /// The height of a cymbal sign.
    private var cymbalHeight: Double {
        (geometry.markHeight(of: .cymbals) + 1).clamped(to: Metrics.cymbalSizes) * geometry.roundShare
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
        let way = figure.step * geometry.row.scale
        let room = max(Metrics.narrowestBlock, way - geometry.gap)
        let height = geometry.markHeight(of: figure.lane)
        if figure.lane.isQuiet {
            return min(height, max(Metrics.narrowestDot, way * Metrics.dotShare))
        }
        if figure.kind == .block {
            return room
        }
        let single = min(height * Metrics.singleShare, Metrics.widestSingle)
        return max(min(Metrics.narrowestMark, way), min(room, single))
    }

    /// The sign of an accent cymbal, larger than usual by a growth in points.
    func cymbal(_ note: Note, growth: Double) -> CymbalSign {
        CymbalSign(note, among: cymbals, height: cymbalHeight + growth, center: geometry.center(of: .cymbals))
            .moved(by: geometry.markX(of: note.position) - (growth > 0 ? 1 : 0))
    }

    /// The sign of an accent cymbal while many bars stand close together or while it has no room for its usual width
    /// before the next one, or nothing if it looks as usual.
    private func cymbal(at index: Int) -> Mark? {
        let note = cymbals[index]
        let next = cymbals[index...].first { !$0.position.isTogether(with: note.position) }
        let room = next.map { ($0.position - note.position) * geometry.row.scale - geometry.gap } ?? .infinity
        let width = cymbalHeight * CymbalSign.widthShare
        guard geometry.roundShare < 1 || room < width else {
            return nil
        }
        let box = Box(
            x: geometry.markX(of: note.position),
            y: geometry.center(of: .cymbals) - cymbalHeight.half,
            width: min(width, max(Metrics.narrowestCymbal, room)),
            height: cymbalHeight
        )
        return CymbalSign.miniature(of: note.drum, in: box, tint: Palette.cymbals)
    }

    /// The upper edge of the loud marks on a line.
    private func top(of lane: Lane) -> Double {
        geometry.center(of: lane) - geometry.markHeight(of: lane).half
    }

    /// The marks of one figure.
    private func marks(of figure: BlocksFigure) -> [Mark] {
        let tint = figure.isCarpet ? Palette.carpet : figure.lane.tint
        guard figure.lane.isQuiet else {
            return figure.notes.indices.flatMap { drumMarks(at: $0, of: figure, tint: tint) }
        }
        let width = width(of: figure)
        let dots = figure.notes.map { quietMark(at: $0.position, on: figure.lane, width: width, tint: tint) }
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
    private func quietMark(at position: Double, on lane: Lane, width: Double, tint: Tint) -> Mark {
        let left = geometry.markX(of: position)
        let center = geometry.center(of: lane)
        let height = geometry.markHeight(of: lane)
        guard lane == .ride else {
            let box = Box(x: left, y: center - height.half, width: width, height: height)
            return .fill(.ellipse(box), tint)
        }
        let reach = width * Metrics.diamondShare
        let rise = height * Metrics.diamondShare
        let corners = [
            Point(x: left, y: center),
            Point(x: left + reach, y: center - rise),
            Point(x: left + reach + reach, y: center),
            Point(x: left + reach, y: center + rise)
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
