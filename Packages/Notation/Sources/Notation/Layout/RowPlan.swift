/// Decides which bars stand on the stage together, so that a drummer always sees a fill as a whole.
///
/// A group usually enters with the last bar of the one before it. So a drummer who plays the last
/// visible bar already sees what follows. The groups never change within a fill.
struct RowPlan {
    /// Bars that stand on the stage together.
    struct Group: Equatable {
        /// The index of the bar whose start brings the group to the stage.
        let entry: Int
        /// The indices of the bars.
        let bars: Range<Int>
    }

    /// The bars to show in the order of their time.
    private let measures: [Measure]
    /// The indices of the bars that each fill reaches into.
    private let fills: [ClosedRange<Int>]
    /// The time that a group has room for, in sixteenth notes.
    private let room: Double

    /// The groups in the order in which they enter the stage.
    var groups: [Group] {
        var plan: [Group] = []
        var entry = 0
        while entry < measures.count {
            let last = lastBar(from: entry)
            let isEnd = last == measures.count - 1
            let first = isEnd ? firstBar(to: last, from: entry) : entry
            plan.append(Group(entry: entry, bars: first..<(last + 1)))
            entry = isEnd ? measures.count : nextEntry(after: entry...last)
        }
        return plan
    }

    /// Prepares the plan for a stage.
    ///
    /// - Parameters:
    ///   - measures: The bars to show in the order of their time.
    ///   - fills: The times of the fills in the order of their time.
    ///   - stage: The place where the bars stand.
    ///   - width: The width in points that the stage has for the hits.
    init(measures: [Measure], fills: [Range<Double>], stage: Stage, width: Double) {
        self.measures = measures
        let places: [ClosedRange<Int>] = fills.compactMap { fill in
            let bars = measures.indices.filter { Timing.overlap(measures[$0].range, fill) }
            return bars.first.flatMap { first in bars.last.map { first...$0 } }
        }
        self.fills = places
        room = Self.room(for: measures, fills: places, stage: stage, width: width)
    }

    /// The time that a group has room for, in sixteenth notes.
    private static func room(
        for measures: [Measure],
        fills: [ClosedRange<Int>],
        stage: Stage,
        width: Double
    ) -> Double {
        let lengths = measures.map { $0.end - $0.start }.sorted()
        guard let first = measures.first, let last = measures.last, !lengths.isEmpty else {
            return 0
        }
        let usual = lengths[lengths.count.half]
        let whole = last.end - first.start
        if let count = stage.barsPerRow {
            return min(whole, Double(count) * usual)
        }
        if width / whole >= stage.narrowestLoopStep {
            return whole
        }
        let comfortable = max(usual, (width / stage.narrowestStep / usual).rounded(.down) * usual)
        let withFills = fills.map { fill in
            measures[fill.upperBound].end - measures[max(0, fill.lowerBound - 1)].start
        }
        .filter { width / $0 >= stage.narrowestFillStep }
        return withFills.reduce(comfortable, max)
    }

    /// Whether a group has room for some bars.
    private func fits(_ bars: ClosedRange<Int>) -> Bool {
        measures[bars.upperBound].end - measures[bars.lowerBound].start <= room + Timing.tolerance
    }

    /// The last bar of the group that enters with a bar: the last one that fits, but never a part of a fill.
    private func lastBar(from entry: Int) -> Int {
        let last = measures.indices[entry...].last { fits(entry...$0) } ?? entry
        let fill = fills.first { $0.lowerBound == entry }
        return max(last, fill?.upperBound ?? entry)
    }

    /// The first bar of the last group, which shows as many of the earlier bars as fit.
    private func firstBar(to last: Int, from entry: Int) -> Int {
        measures.indices[...entry].first { fits($0...last) } ?? entry
    }

    /// The bar with which the next group enters the stage.
    private func nextEntry(after group: ClosedRange<Int>) -> Int {
        let last = group.upperBound
        let next: Int
        if let fill = fills.first(where: { $0.contains(last) && $0.lowerBound > group.lowerBound }) {
            let runUp = fill.lowerBound - 1
            let hasRunUp = runUp > group.lowerBound && fits(runUp...fill.upperBound)
            next = fill.upperBound == last ? last + 1 : hasRunUp ? runUp : fill.lowerBound
        } else if fills.contains(where: { $0.lowerBound == last + 1 && !fits(last...$0.upperBound) }) {
            next = last + 1
        } else {
            next = max(group.lowerBound + 1, last)
        }
        // A group that would enter in the middle of a fill waits for its end.
        let running = fills.first { $0.lowerBound < next && $0.contains(next) }
        return running.map { min(measures.count - 1, $0.upperBound + 1) } ?? next
    }
}
