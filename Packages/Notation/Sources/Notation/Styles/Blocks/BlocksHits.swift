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
        static let standWidth: Double = 1
        static let standOpacity: Double = 0.24
        /// The width of a sixteenth note from which the stands begin to show, and that from which they show in full.
        static let faintStep: Double = 0.45
        static let fullStep: Double = 3.45
        /// The narrowest block and dot while many bars stand close together.
        static let narrowestBlock: Double = 0.5
        static let narrowestDot: Double = 0.8
        /// The part of the way to the next dot that a dot covers then.
        static let dotShare: Double = 0.6
    }

    /// The figures on all lines but those of the accent cymbals.
    let figures: [BlocksFigure]
    /// The accent cymbals of the row.
    let cymbals: [Note]
    /// The signs of the accent cymbals.
    private let signs: CymbalSigns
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
            + cymbals.map { cymbal in signs.sign(of: cymbal).mark(tint: Palette.cymbals, growth: 0) }
    }

    /// The thin stands that tie an accent cymbal to the drum that is hit with it.
    private var stands: [Mark] {
        let share = geometry.share(from: Metrics.faintStep, to: Metrics.fullStep)
        return cymbals.compactMap { cymbal in
            let near = geometry.row.notes.between(cymbal.position - 1, cymbal.position + 1)
            let drums = near.filter { note in
                (note.drum.isSkin || note.drum == .kick) && note.position.isTogether(with: cymbal.position)
            }
            let tops = drums.map { top(of: Lane($0.drum)) }
            guard share > 0, let end = tops.min() else {
                return nil
            }
            let lane = Lane(cymbal.drum)
            let start = geometry.center(of: lane) + signs.height(on: lane).half
            let stand = Box(
                x: signs.x(of: cymbal) + 1,
                y: start,
                width: Metrics.standWidth * geometry.roundShare,
                height: max(0, end - start - 1)
            )
            return .fill(.box(stand), Palette.cymbals.opacity(Metrics.standOpacity * share))
        }
    }

    /// Finds the figures of a row.
    init(geometry: RowGeometry) {
        self.geometry = geometry
        let row = geometry.row
        let notesByLane = Dictionary(grouping: row.notes) { Lane($0.drum) }
        figures = Lane.upwards.filter { !$0.isAccent }.flatMap { lane in
            BlocksFigure.figures(on: lane, notes: notesByLane[lane] ?? [], measures: row.measures)
        }
        cymbals = row.ownNotes.filter(\.drum.isAccent)
        signs = CymbalSigns(geometry: geometry, anchor: .edge)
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

    /// The sign of an accent cymbal that sounds.
    func soundingCymbal(_ cymbal: Note, growth: Double) -> Mark {
        signs.sign(of: cymbal).mark(tint: Palette.hit, growth: growth)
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
        let dots = figure.notes.flatMap { quietSign(of: $0, width: width).marks(tint: tint) }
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

    /// The small sign of a hit on a quiet line.
    private func quietSign(of note: Note, width: Double) -> QuietSign {
        let lane = Lane(note.drum)
        let height = geometry.markHeight(of: lane)
        let box = Box(
            x: geometry.markX(of: note.position),
            y: geometry.center(of: lane) - height.half,
            width: width,
            height: height
        )
        return QuietSign(drum: note.drum, inPlaceOf: box)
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
        geometry.row.measures.hasPulse(at: position)
    }
}
