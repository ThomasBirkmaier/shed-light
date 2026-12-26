/// The place of every bar when a whole song stands on the screen like a page of text.
///
/// Every section starts a new line. Fewer bars in a line make them larger; then the page is higher than the screen.
public struct SongMap: Equatable, Sendable {
    /// Bars that stand side by side.
    public struct Line: Equatable, Sendable {
        /// The index of the section that the bars belong to.
        public let section: Int
        /// The indices of the bars in the song.
        public let bars: Range<Int>
        /// The number of bars of the section that stand in earlier lines.
        public let offset: Int
        /// The distance of the line from the top of the page.
        public let y: Double
    }

    /// Bars that stand side by side before the page gives them a place.
    private struct Part {
        /// The index of the section that the bars belong to.
        let section: Int
        /// The indices of the bars in the song.
        let bars: Range<Int>
        /// The number of bars of the section that stand in earlier lines.
        let offset: Int
    }

    /// The measures of the page in points unless a comment says otherwise.
    private enum Metrics {
        /// The width of the names on a wide and on an upright screen.
        static let wideMargin: Double = 104
        static let uprightMargin: Double = 76
        /// The space at the right edge.
        static let trailingSpace: Double = 8
        /// The space for the numbers of the bars above the first line, and without them.
        static let rulerHeight: Double = 18
        static let topSpace: Double = 4
        /// The space above a section when the whole song is on the screen, and when the bars are larger.
        static let smallGap: Double = 4
        static let largeGap: Double = 10
        /// The space at the bottom of the page.
        static let bottomSpace: Double = 3
        /// The highest line when the whole song is on the screen.
        static let highestLine: Double = 64
        /// The lowest and the highest line when the bars are larger, and the largest share of the screen.
        static let lowestLargeLine: Double = 24
        static let highestLargeLine: Double = 170
        static let largestShare: Double = 0.48
        /// The height of a large line as a share of the width of a bar.
        static let lineShape: Double = 0.72
        /// The space below a high and a low line.
        static let highLineGap: Double = 3
        static let lowLineGap: Double = 1.5
        /// How much the width of a bar counts against the height of a line.
        static let widthWeight: Double = 1.3
        /// How much better a page is on which every section has a single line.
        static let singleLineBonus: Double = 1.3
        /// The number of bars that belong together in most songs.
        static let phrase: Int = 4
        /// The smallest number of bars for the width of the page.
        static let fewestBars: Int = 8
    }

    // The numbers are the choices themselves.
    // swiftlint:disable no_magic_numbers

    /// The numbers of bars that the page can have in a line when the whole song is on the screen.
    private static let pageChoices: [Int] = [64, 48, 32, 24, 16, 12, 8]
    /// The numbers of bars in a line when the bars are larger.
    private static let zoomSteps: [Int] = [48, 32, 24, 16, 12, 8, 6, 4]
    /// The number of bars in a line that only an upright screen offers.
    private static let uprightStep: Int = 2

    // swiftlint:enable no_magic_numbers

    /// The numbers of bars in a line that the drummer can choose; with the first one, the whole song is on the screen.
    public let levels: [Int]
    /// The largest number of bars in a line.
    public let barsPerLine: Int
    /// The lines from top to bottom.
    public let lines: [Line]
    /// The place of each bar on the page.
    public let bars: [Box]
    /// The height of the page.
    public let height: Double
    /// The width of the names to the left of the bars.
    public let margin: Double

    /// Whether every section has a single line, so that the number of a bar stands above all of them.
    public var hasRuler: Bool { lines.allSatisfy { $0.offset == 0 } }

    /// Lays out a song.
    ///
    /// - Parameters:
    ///   - sections: The indices of the bars of each section.
    ///   - barsPerLine: The number of bars in a line that the drummer wants, or nothing for the whole song at once.
    ///   - stage: The place for the page.
    public init(sections: [Range<Int>], barsPerLine: Int?, stage: Stage) {
        let isWide = stage.width > stage.height
        margin = isWide ? Metrics.wideMargin : Metrics.uprightMargin
        let width = max(1, stage.width - margin - Metrics.trailingSpace)
        let gaps = Double(max(0, sections.count - 1)) * Metrics.smallGap
        let room = max(1, stage.height - Metrics.rulerHeight - gaps)
        let page = Self.page(for: sections, width: width, room: room)
        levels = [page] + Self.zoomSteps.filter { $0 < page } + (isWide ? [] : [Self.uprightStep])
        let count = Self.nearest(to: barsPerLine ?? page, in: levels)
        let parts = Self.parts(of: sections, barsPerLine: count)
        let barWidth = width / Double(count)
        let share = (room - Metrics.bottomSpace) / Double(max(1, parts.count))
        let isPage = count == page
        let lineHeight =
            isPage
            ? min(share, Metrics.highestLine)
            : Self.largeLineHeight(barWidth: barWidth, share: share, stageHeight: stage.height)
        let isHigh = lineHeight > Metrics.lowestLargeLine
        let gap = isPage ? Metrics.smallGap : Metrics.largeGap
        var end = isPage || parts.count == sections.count ? Metrics.rulerHeight : Metrics.topSpace
        lines = parts.map { part in
            let y = end + (part.offset == 0 && part.section > 0 ? gap : 0)
            end = y + lineHeight
            return Line(section: part.section, bars: part.bars, offset: part.offset, y: y)
        }
        let left = margin
        bars = lines.flatMap { line in
            line.bars.indices.map { index in
                Box(
                    x: left + Double(index - line.bars.lowerBound) * barWidth,
                    y: line.y,
                    width: barWidth,
                    height: lineHeight - (isHigh ? Metrics.highLineGap : Metrics.lowLineGap)
                )
            }
        }
        self.barsPerLine = count
        height = isPage ? stage.height : max(stage.height, end)
    }

    /// The height of a line whose bars are larger than on a page with the whole song.
    ///
    /// - Parameters:
    ///   - barWidth: The width of a bar.
    ///   - share: The height with which all lines fill the screen.
    ///   - stageHeight: The height of the screen.
    /// - Returns: The height, within the limits for a line that a drummer can read.
    private static func largeLineHeight(barWidth: Double, share: Double, stageHeight: Double) -> Double {
        let lowest = max(share, Metrics.lowestLargeLine)
        let highest = min(stageHeight * Metrics.largestShare, Metrics.highestLargeLine)
        return (barWidth * Metrics.lineShape).clamped(to: lowest...max(lowest, highest))
    }

    /// The number of bars in a line with which the whole song looks best on the screen.
    private static func page(for sections: [Range<Int>], width: Double, room: Double) -> Int {
        let longest = sections.map(\.count).max() ?? 0
        let phrases = (longest + Metrics.phrase - 1) / Metrics.phrase
        let whole = max(Metrics.fewestBars, phrases * Metrics.phrase)
        let choices = [whole] + pageChoices.filter { $0 < whole }
        let sizes = choices.map { count in
            let lineCount = parts(of: sections, barsPerLine: count).count
            let size = min(room / Double(max(1, lineCount)), width / Double(count) * Metrics.widthWeight)
            return size * (lineCount == sections.count ? Metrics.singleLineBonus : 1)
        }
        let best = sizes.indices.max { sizes[$0] < sizes[$1] } ?? 0
        return choices[best]
    }

    /// The bars of each line.
    private static func parts(
        of sections: [Range<Int>],
        barsPerLine: Int
    ) -> [Part] {
        sections.enumerated().flatMap { section, bars in
            stride(from: 0, to: bars.count, by: barsPerLine).map { offset in
                let start = bars.lowerBound + offset
                let end = min(start + barsPerLine, bars.upperBound)
                return Part(section: section, bars: start..<end, offset: offset)
            }
        }
    }

    /// The level that comes closest to a number of bars.
    private static func nearest(to count: Int, in levels: [Int]) -> Int {
        levels.min { abs($0 - count) < abs($1 - count) } ?? count
    }

    /// The bar at a place on the page, or the nearest one beside the bars.
    public func bar(atX x: Double, y: Double) -> Int {
        guard let line = lines.last(where: { $0.y <= y }) ?? lines.first, let width = bars.first?.width else {
            return 0
        }
        let place = Int(((x - margin) / width).clamped(to: 0...Double(line.bars.count - 1)))
        return line.bars.lowerBound + place
    }
}
