/// The ground of a row: the panels of the fills, the beats and the names.
struct RowGround {
    /// How the beats are divided.
    enum Division {
        /// Each beat is a field, lighter or darker than its neighbours.
        case fields
        /// A line stands at the start of each beat.
        case lines
    }

    /// The measures of the ground, in points unless a comment says otherwise.
    private enum Metrics {
        static let panelRadius: Double = 8
        /// How many times the radius fits into the width of a narrow panel.
        static let panelRadiusParts: Double = 3
        /// How far a panel reaches above the lines of the drums.
        static let panelOverlap: Double = 2
        static let lineWidth: Double = 1
        /// The upper end of the line at the start of a bar.
        static let barLineTop: Double = 35
        /// The size of all texts.
        static let textSize: Double = 12
        /// The space between a line and the text beside it.
        static let textInset: Double = 4
        static let numberBaseline: Double = 47
        /// The width of a beat from which it has its number.
        ///
        /// In narrower bars only the first beats would have one, and a row of ones tells nothing.
        static let numberedBeat: Double = 17
        /// The width of a beat and of a bar from which each of them has its line.
        static let linedBeat: Double = 5
        static let linedBar: Double = 9
        /// The number of bars from one line to the next if there is no room for all of them.
        static let barsPerLine: Int = 4
        /// The smallest distance between the baselines of two names.
        static let nameDistance: Double = 12.5
        /// How far the baseline lies below the middle of a name, as a share of its size.
        static let baselineShare: Double = 0.36
        static let nameOpacity: Double = 0.82
        /// The number of fields after which the colors of the fields start again.
        static let fieldShades: Int = 2
    }

    /// The places of the row.
    let geometry: RowGeometry
    /// The beats of the row in the order of their time.
    let beats: [Beat]
    /// How the beats are divided.
    let division: Division

    /// The names of the drums of the song, each beside its line.
    var names: [Mark] {
        var lowest = Double.infinity
        return Lane.upwards.filter(geometry.lanes.contains).map { lane in
            let wish = geometry.center(of: lane) + Metrics.textSize * Metrics.baselineShare
            let baseline = min(wish, lowest - Metrics.nameDistance)
            lowest = baseline
            return .label(
                Label(
                    text: lane.rawValue,
                    origin: Point(x: 0, y: baseline),
                    size: Metrics.textSize,
                    weight: .regular,
                    tint: Palette.ink.opacity(Metrics.nameOpacity)
                )
            )
        }
    }

    /// The panels behind the fills; one that goes on in the next row reaches beyond the end of this one.
    private var fillPanels: [Mark] {
        let row = geometry.row
        let top = RowGeometry.headHeight - Metrics.panelOverlap
        return row.fills.map { fill in
            let start = geometry.x(of: fill.lowerBound) - Metrics.lineWidth.half
            let end = geometry.x(of: fill.upperBound) - Metrics.lineWidth.half
            let box = Box(x: start, y: top, width: end - start, height: row.height - top)
            let radius = min(Metrics.panelRadius, box.width / Metrics.panelRadiusParts)
            return .fill(.box(box, radius: radius), Palette.panel)
        }
    }

    /// The lines above the fields of the fills.
    private var fillEdges: [Mark] {
        let top = RowGeometry.headHeight - Metrics.panelOverlap
        return geometry.row.fills.map { fill in
            let start = geometry.x(of: fill.lowerBound)
            let width = geometry.x(of: fill.upperBound) - Metrics.lineWidth - start
            return .fill(.box(Box(x: start, y: top, width: width, height: Metrics.panelOverlap)), Palette.ink)
        }
    }

    /// Draws the ground.
    ///
    /// - Parameter playedBeat: The index of the beat that is played, or nothing if the row is not played.
    /// - Returns: The marks in the order in which they are drawn.
    func marks(playedBeat: Int?) -> [Mark] {
        let numbered = beats.enumerated().map { index, beat in (beat: beat, isPlayed: index == playedBeat) }
        let numbers = numbered.compactMap(number)
        switch division {
        case .fields:
            return numbered.map(field) + fillEdges + numbers

        case .lines:
            return fillPanels + beats.filter(hasLine).map(line) + numbers
        }
    }

    /// Whether there is room for the line of a beat.
    private func hasLine(_ beat: Beat) -> Bool {
        let scale = geometry.row.scale
        guard beat.isFirst else {
            return beat.length * scale >= Metrics.linedBeat
        }
        return beat.measure.length * scale >= Metrics.linedBar
            || (beat.measure.number - 1).isMultiple(of: Metrics.barsPerLine)
    }

    /// The field of a beat: the first one of a bar stands out most, then calm and calmer ones take turns.
    private func field(of beat: Beat, isPlayed: Bool) -> Mark {
        let isEven = beat.number.isMultiple(of: Metrics.fieldShades)
        let tint =
            isPlayed
            ? Palette.playedField
            : beat.isFirst ? Palette.firstField : isEven ? Palette.darkField : Palette.field
        let isLast = geometry.row.measures.contains { abs($0.end - beat.end) < Timing.tolerance }
        let width = beat.length * geometry.row.scale - (isLast ? Metrics.lineWidth : 0)
        let top = RowGeometry.headHeight
        let box = Box(x: geometry.x(of: beat.start), y: top, width: width, height: geometry.row.height - top)
        return .fill(.box(box), tint)
    }

    /// The line of a beat.
    private func line(of beat: Beat) -> Mark {
        let top = beat.isFirst ? Metrics.barLineTop : RowGeometry.headHeight
        let box = Box(
            x: geometry.x(of: beat.start) - Metrics.lineWidth.half,
            y: top,
            width: Metrics.lineWidth,
            height: geometry.row.height - top
        )
        return .fill(.box(box), beat.isFirst ? Palette.barLine : Palette.beatLine)
    }

    /// The number of a beat, as far as it fits.
    private func number(of beat: Beat, isPlayed: Bool) -> Mark? {
        guard beat.length * geometry.row.scale >= Metrics.numberedBeat else {
            return nil
        }
        return .label(
            Label(
                text: String(beat.number),
                origin: Point(
                    x: geometry.x(of: beat.start) + Metrics.textInset,
                    y: Metrics.numberBaseline
                ),
                size: Metrics.textSize,
                weight: isPlayed || beat.isFirst ? .semibold : .regular,
                tint: isPlayed ? Palette.hit : beat.isFirst ? Palette.ink : Palette.mutedInk
            )
        )
    }
}
