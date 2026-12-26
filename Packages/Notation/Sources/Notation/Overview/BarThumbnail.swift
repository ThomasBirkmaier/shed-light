/// A bar as a small picture: every hit is a dash at the height of its drum, and a fill shines through.
public struct BarThumbnail: Equatable, Sendable {
    /// The measures of the picture in points unless a comment says otherwise.
    private enum Metrics {
        /// The width from which a bar has room for the colors of the drums.
        static let colorfulWidth: Double = 44
        /// The size from which a bar has room for its number.
        static let numberedWidth: Double = 90
        static let numberedHeight: Double = 60
        /// The size of the number and the place of its baseline.
        static let numberSize: Double = 15
        static let numberX: Double = 5
        static let numberY: Double = 15
        /// The space above the hits: with the number, in a high bar, and in a low bar.
        static let numberedHead: Double = 18
        static let highHead: Double = 4
        static let lowHead: Double = 2
        static let highBar: Double = 40
        /// The space below the hits.
        static let foot: Double = 2
        /// The part of its time and of its line that a hit covers.
        static let hitShare: Double = 0.72
        /// The largest hit.
        static let widestHit: Double = 9
        static let highestHit: Double = 12
        /// The height of the line above a fill.
        static let fillLine: Double = 3
        /// How much a fill covers the bar, with the colors of the drums and without.
        static let colorfulFillOpacity: Double = 0.17
        static let plainFillOpacity: Double = 0.78
        /// How much a hit without a color of its own covers the bar.
        static let plainHitOpacity: Double = 0.62
    }

    /// A hit as a share of the bar.
    private struct Dash: Equatable {
        /// The distance from the start of the bar as a share of its length.
        let start: Double
        /// The number of lines below the hit.
        let line: Int
        /// The color of the drum.
        let tint: Tint
        /// Whether the hit belongs to a fill.
        let isInFill: Bool
    }

    /// The hits.
    private let dashes: [Dash]
    /// The parts of the bar that belong to a fill, as shares of its length.
    private let fills: [ClosedRange<Double>]
    /// The length of the bar in sixteenth notes.
    private let length: Double
    /// The number of lines for the drums of the song.
    private let lineCount: Int

    /// Collects the hits of a bar.
    ///
    /// - Parameters:
    ///   - measure: The bar.
    ///   - score: The hits of the song.
    ///   - fills: The times of the fills of the song.
    ///   - lanes: The lines for the drums of the song from bottom to top.
    private init(measure: Measure, score: Score, fills: [Range<Double>], lanes: [Lane]) {
        let duration = max(1, measure.end - measure.start)
        let near = fills.filter { Timing.overlap($0, measure.range) }
        length = duration
        lineCount = max(1, lanes.count)
        self.fills = near.map { fill in
            let start = ((fill.lowerBound - measure.start) / duration).clamped(to: 0...1)
            let end = ((fill.upperBound - measure.start) / duration).clamped(to: 0...1)
            return start...max(start, end)
        }
        dashes = score.notes(in: measure.range).compactMap { note in
            let lane = Lane(note.drum)
            return lanes.firstIndex(of: lane).map { line in
                Dash(
                    start: (note.position - measure.start) / duration,
                    line: line,
                    tint: lane.tint,
                    isInFill: near.contains { $0.contains(note.position) }
                )
            }
        }
    }

    /// Collects the hits of all bars of a song.
    ///
    /// - Parameters:
    ///   - measures: The bars.
    ///   - score: The hits of the song.
    ///   - fills: The times of the fills of the song.
    /// - Returns: The pictures of the bars; all of them give a drum the same height.
    public static func all(of measures: [Measure], score: Score, fills: [Range<Double>]) -> [Self] {
        let used = Set(score.notes.map { Lane($0.drum) })
        let lanes = Lane.upwards.filter(used.contains)
        return measures.map { Self(measure: $0, score: score, fills: fills, lanes: lanes) }
    }

    /// Draws the number of the bar.
    private static func label(for number: Int) -> Mark {
        .label(
            Label(
                text: String(number),
                origin: Point(x: Metrics.numberX, y: Metrics.numberY),
                size: Metrics.numberSize,
                weight: .semibold,
                tint: Palette.beatNumber.tint
            )
        )
    }

    /// Draws the bar.
    ///
    /// - Parameters:
    ///   - width: The width of the picture.
    ///   - height: The height of the picture.
    ///   - number: The number of the bar in its section; it shows only if there is room for it.
    /// - Returns: The marks for a transparent ground.
    public func marks(width: Double, height: Double, number: Int) -> [Mark] {
        let isColorful = width >= Metrics.colorfulWidth
        let isNumbered = width >= Metrics.numberedWidth && height >= Metrics.numberedHeight
        let head =
            isNumbered
            ? Metrics.numberedHead : height > Metrics.highBar ? Metrics.highHead : Metrics.lowHead
        return fillMarks(width: width, height: height, isColorful: isColorful)
            + hitMarks(width: width, height: height, head: head, isColorful: isColorful)
            + (isNumbered ? [Self.label(for: number)] : [])
    }

    /// Draws the ground of the fills.
    private func fillMarks(width: Double, height: Double, isColorful: Bool) -> [Mark] {
        fills.flatMap { fill in
            let x = fill.lowerBound * width
            let fillWidth = (fill.upperBound - fill.lowerBound) * width
            let ground = Mark.fill(
                .box(Box(x: x, y: 0, width: fillWidth, height: height)),
                Palette.fill.tint.opacity(
                    isColorful ? Metrics.colorfulFillOpacity : Metrics.plainFillOpacity
                )
            )
            let line = Mark.fill(
                .box(Box(x: x, y: 0, width: fillWidth, height: Metrics.fillLine)),
                Palette.fill.tint
            )
            return isColorful ? [ground, line] : [ground]
        }
    }

    /// Draws the hits.
    private func hitMarks(width: Double, height: Double, head: Double, isColorful: Bool) -> [Mark] {
        let lineHeight = max(0, height - head - Metrics.foot) / Double(lineCount)
        let hitWidth = (width / length * Metrics.hitShare).clamped(to: 1...Metrics.widestHit)
        let hitHeight = (lineHeight * Metrics.hitShare).clamped(to: 1...Metrics.highestHit)
        return dashes.map { dash in
            let middle = height - Metrics.foot - Double(dash.line) * lineHeight - lineHeight.half
            let plain = Palette.now.tint.opacity(dash.isInFill ? 1 : Metrics.plainHitOpacity)
            return .fill(
                .box(
                    Box(
                        x: (dash.start * width).clamped(to: 0...max(0, width - hitWidth)),
                        y: middle - hitHeight.half,
                        width: hitWidth,
                        height: hitHeight
                    )
                ),
                isColorful ? dash.tint : plain
            )
        }
    }
}
