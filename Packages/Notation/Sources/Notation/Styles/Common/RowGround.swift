/// The ground of a row: the panel of the fill, the beats and the names.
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
        static let panelRadius: Double = 6
        static let barLineWidth: Double = 2
        static let beatLineWidth: Double = 1
        static let numberBaseline: Double = 16
        static let numberInset: Double = 5
        static let numberSize: Double = 19
        static let playedNumberSize: Double = 22
        /// The width of a beat below which only the first number of a bar fits.
        static let narrowestNumbered: Double = 30
        /// The width of a beat from which a dot marks its middle.
        static let narrowestDotted: Double = 70
        static let dotSize: Double = 4
        static let dotTop: Double = 8
        static let nameSizes: ClosedRange<Double> = 13...18
        /// The smallest distance between the baselines of two names.
        static let nameDistance: Double = 11.5
        /// How far the baseline lies below the middle of a name, as a share of its size.
        static let baselineShare: Double = 0.34
        static let nameOpacity: Double = 0.95
        /// The opacity of the name of a drum that rests in the whole row.
        static let restingNameOpacity: Double = 0.4
        static let playedBeatOpacity: Double = 0.08
        /// The number of fields after which the colors of the fields start again.
        static let fieldShades: Int = 2
        static let fillEdge: Double = 2
        static let fillOpacity: Double = 0.08
    }

    /// The places of the row.
    let geometry: RowGeometry
    /// The beats of the row in the order of their time.
    let beats: [Beat]
    /// How the beats are divided.
    let division: Division
    /// Returns the color of the name of a line.
    let nameTint: @Sendable (Lane) -> Tint

    /// The panels behind the fills.
    private var fillPanels: [Mark] {
        let row = geometry.row
        return row.fills.map { fill in
            let start = geometry.x(of: max(row.range.lowerBound, fill.lowerBound)) - Metrics.barLineWidth.half
            let end = geometry.x(of: min(row.range.upperBound, fill.upperBound)) - Metrics.barLineWidth.half
            let box = Box(x: start, y: 0, width: end - start, height: row.height)
            return .fill(.box(box, radius: Metrics.panelRadius), Palette.panel.tint)
        }
    }

    /// The light over the fields of a fill, with an edge at the top.
    private var fillLights: [Mark] {
        let row = geometry.row
        return row.fills.flatMap { fill -> [Mark] in
            let start = geometry.x(of: max(row.range.lowerBound, fill.lowerBound))
            let end = geometry.x(of: min(row.range.upperBound, fill.upperBound)) - Metrics.barLineWidth
            let light = Box(x: start, y: 0, width: end - start, height: row.height)
            let edge = Box(x: start, y: 0, width: end - start, height: Metrics.fillEdge)
            return [
                .fill(.box(light), Palette.playedBeat.tint.opacity(Metrics.fillOpacity)),
                .fill(.box(edge), Palette.fill.tint)
            ]
        }
    }

    /// The names of the drums of the song, each beside its line; those that the row does not use are pale.
    private var names: [Mark] {
        let used = Set(geometry.row.ownNotes.map { Lane($0.drum) })
        var lowest = Double.infinity
        return Lane.upwards.filter(geometry.lanes.contains).map { lane in
            let size = geometry.height(of: lane).clamped(to: Metrics.nameSizes)
            let wish = geometry.center(of: lane) + size * Metrics.baselineShare
            let baseline = min(wish, lowest - Metrics.nameDistance)
            lowest = baseline
            let opacity = used.contains(lane) ? Metrics.nameOpacity : Metrics.restingNameOpacity
            return .label(
                Label(
                    text: lane.rawValue,
                    origin: Point(x: 0, y: baseline),
                    size: size,
                    weight: .bold,
                    tint: nameTint(lane).opacity(opacity)
                )
            )
        }
    }

    /// Draws the ground.
    ///
    /// - Parameter playedBeat: The index of the beat that is played, or nothing if the row is not played.
    /// - Returns: The marks in the order in which they are drawn.
    func marks(playedBeat: Int?) -> [Mark] {
        let numbered = beats.enumerated().map { index, beat in (beat: beat, isPlayed: index == playedBeat) }
        switch division {
        case .fields:
            return numbered.map(field) + fillLights + numbered.flatMap(numbers) + names

        case .lines:
            return fillPanels
                + numbered.flatMap { lines(of: $0, isPlayed: $1) + numbers(of: $0, isPlayed: $1) } + names
        }
    }

    /// The field of a beat: the first one of a bar is the lightest, then dark and less dark ones take turns.
    private func field(of beat: Beat, isPlayed: Bool) -> Mark {
        let isEven = beat.number.isMultiple(of: Metrics.fieldShades)
        let color: Palette =
            isPlayed ? .playedField : beat.isFirst ? .firstField : isEven ? .darkField : .field
        let isLast = geometry.row.measures.contains { abs($0.end - beat.end) < Timing.tolerance }
        let width = beat.length * geometry.row.scale - (isLast ? Metrics.barLineWidth : 0)
        return .fill(
            .box(Box(x: geometry.x(of: beat.start), y: 0, width: width, height: geometry.row.height)),
            color.tint
        )
    }

    /// The light and the line of a beat.
    private func lines(of beat: Beat, isPlayed: Bool) -> [Mark] {
        let left = geometry.x(of: beat.start)
        let width = beat.length * geometry.row.scale
        let height = geometry.row.height
        var marks: [Mark] = []
        if isPlayed {
            let light = Palette.playedBeat.tint.opacity(Metrics.playedBeatOpacity)
            marks.append(.fill(.box(Box(x: left, y: 0, width: width, height: height)), light))
        }
        let lineWidth = beat.isFirst ? Metrics.barLineWidth : Metrics.beatLineWidth
        let lineTop = beat.isFirst ? 0 : RowGeometry.headHeight - Metrics.barLineWidth
        let line = Box(x: left - lineWidth.half, y: lineTop, width: lineWidth, height: height - lineTop)
        let lineColor: Palette = beat.isFirst ? .barLine : .beatLine
        marks.append(.fill(.box(line), lineColor.tint))
        return marks
    }

    /// The number of a beat and the dot in its middle, as far as they fit.
    private func numbers(of beat: Beat, isPlayed: Bool) -> [Mark] {
        let width = beat.length * geometry.row.scale
        var marks: [Mark] = []
        if beat.isFirst || width >= Metrics.narrowestNumbered {
            marks.append(number(of: beat, isPlayed: isPlayed))
        }
        if width > Metrics.narrowestDotted {
            // The dot stands where a drummer counts "and".
            let middle = geometry.x(of: beat.start + beat.length.half)
            let dot = Box(x: middle, y: Metrics.dotTop, width: Metrics.dotSize, height: Metrics.dotSize)
            marks.append(.fill(.ellipse(dot), Palette.beatLine.tint))
        }
        return marks
    }

    /// The number of a beat.
    private func number(of beat: Beat, isPlayed: Bool) -> Mark {
        let color: Palette = isPlayed ? .now : beat.isFirst ? .barNumber : .beatNumber
        return .label(
            Label(
                text: String(beat.number),
                origin: Point(x: geometry.x(of: beat.start) + Metrics.numberInset, y: Metrics.numberBaseline),
                size: isPlayed ? Metrics.playedNumberSize : Metrics.numberSize,
                weight: isPlayed || beat.isFirst ? .black : .semibold,
                tint: color.tint
            )
        )
    }
}
