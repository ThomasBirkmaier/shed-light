/// How much of the song its line shows, and which part.
///
/// Places are numbers of bars from the start of the song, widths are points.
struct SongLineLayout: Equatable {
    /// The measures of the line in points unless a comment says otherwise.
    private enum Metrics {
        /// The width of a bar while a part of the song repeats, and while the whole song plays.
        static let loopWidths: ClosedRange<Double> = 1...24
        static let songWidths: ClosedRange<Double> = 12...24
        /// The widest bar that a short song gets so that it fills the line.
        static let widestFittingBar: Double = 22
        /// The widest bar that two fingers can make.
        static let widestBar: Double = 46
        /// The part of the line that the loop or a section fills.
        static let filledShare: Double = 0.62
        /// The space at both ends of the song.
        static let edge: Double = 22
        /// The space around a loop that stands still in the middle of the line.
        static let loopRoom: Double = 30
        /// How far the middle of the line runs ahead of the time that plays, as a share of its width.
        static let lead: Double = 0.16
    }

    /// The width of the line.
    let width: Double
    /// The number of bars of the song.
    let barCount: Int
    /// The usual number of bars of a section.
    let usualSectionLength: Double

    /// The width of a bar with which the whole song stands on the line.
    private var fittingWidth: Double {
        max(0, width - Metrics.edge - Metrics.edge) / Double(max(barCount, 1))
    }

    /// The narrowest bar that two fingers can make.
    private var narrowestWidth: Double { min(fittingWidth, Metrics.widestFittingBar) }

    /// Describes the line of a song.
    ///
    /// - Parameters:
    ///   - width: The width of the line.
    ///   - sectionLengths: The number of bars of each section.
    init(width: Double, sectionLengths: [Int]) {
        self.width = width
        barCount = sectionLengths.reduce(0, +)
        let sorted: [Int] = sectionLengths.sorted()
        usualSectionLength = Double(sorted.isEmpty ? 1 : sorted[sorted.count / (1 + 1)])
    }

    /// Returns the width of a bar, so that the loop with its neighbors or a section of the song has room.
    ///
    /// - Parameters:
    ///   - loop: The bars that repeat, or nothing if the whole song does.
    ///   - zoom: How many times wider the drummer wants the bars.
    /// - Returns: The width.
    func barWidth(around loop: Range<Double>?, zoom: Double) -> Double {
        limited(usualBarWidth(around: loop) * zoom)
    }

    /// Returns how many times wider than usual a bar is.
    func zoom(ofBarWidth barWidth: Double, around loop: Range<Double>?) -> Double {
        limited(barWidth) / usualBarWidth(around: loop)
    }

    /// Tells whether the whole song stands on the line.
    func showsAll(barWidth: Double) -> Bool {
        barWidth <= fittingWidth
    }

    /// Returns the place in the middle of the line: that of the loop if it has room, or else a little after the time
    /// that plays.
    ///
    /// - Parameters:
    ///   - loop: The bars that repeat, or nothing if the whole song does.
    ///   - place: The place that plays.
    ///   - barWidth: The width of a bar.
    /// - Returns: The place.
    func center(around loop: Range<Double>?, place: Double, barWidth: Double) -> Double {
        if let loop: Range<Double>, loop.length * barWidth < width - Metrics.loopRoom {
            return kept((loop.lowerBound + loop.upperBound).half, barWidth: barWidth)
        }
        return kept(place + Metrics.lead * width / barWidth, barWidth: barWidth)
    }

    /// Returns the place itself, or the nearest one at which the line is full of bars.
    func kept(_ center: Double, barWidth: Double) -> Double {
        guard !showsAll(barWidth: barWidth) else {
            return Double(barCount).half
        }
        let reach: Double = (width.half - Metrics.edge) / barWidth
        return center.clamped(to: reach...max(reach, Double(barCount) - reach))
    }

    /// Returns the width of a bar without a wish of the drummer.
    private func usualBarWidth(around loop: Range<Double>?) -> Double {
        let widths: ClosedRange<Double> = loop == nil ? Metrics.songWidths : Metrics.loopWidths
        return (Metrics.filledShare * width / max(loop?.length ?? usualSectionLength, 1)).clamped(to: widths)
    }

    /// Returns a width of a bar within the limits.
    private func limited(_ barWidth: Double) -> Double {
        barWidth.clamped(to: narrowestWidth...Metrics.widestBar)
    }
}
