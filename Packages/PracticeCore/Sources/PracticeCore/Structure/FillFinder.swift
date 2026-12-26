/// Finds the fills of a song.
///
/// It compares every beat with the same beat of the other bars around it. A fill is a row of beats that differ from
/// most of them and have many strokes on the snare or the toms.
///
/// A row that lasts for many bars can be another beat, so its bars are compared once more, only with each other.
struct FillFinder {
    /// What the comparison found out about a beat.
    private struct Beat {
        let range: PositionRange
        let pattern: BeatPattern
        let patternWithoutKick: BeatPattern

        /// The start of the beat of the time signature that holds the first loud stroke of the hands.
        let handStart: Position
        let handStrokes: Int
        let tomStrokes: Int
        var differs: Bool = false
        var isBusy: Bool = false
        var isKey: Bool = false

        /// Returns how much two beats are alike, from 0 to 1.
        ///
        /// A running kick must not hide what the hands play, so the comparison without the kick counts as well.
        func similarity(to other: Self) -> Double {
            min(
                pattern.similarity(to: other.pattern),
                patternWithoutKick.similarity(to: other.patternWithoutKick)
            )
        }
    }

    /// A row of beats that can become a fill.
    private struct Run {
        var range: PositionRange
        var hasKey: Bool
        var strokes: Int
    }

    /// The number of bars before and after a bar that it is compared with.
    private static let reach: Int = 16

    /// The number of bars before and after a bar that it is compared with if its section is too short.
    private static let shortReach: Int = 4

    /// The number of bars that a section must offer for a comparison.
    private static let minimumCompanions: Int = 2

    /// Two beats are alike if they share more than this part of their strokes.
    private static let alikeShare: Double = 0.55

    /// A beat differs if less than this part of the other beats is like it.
    private static let differingShare: Double = 0.3

    /// The quietest stroke that counts as an accent of a fill, not as a ghost note.
    private static let minimumVelocity: UInt8 = 45

    /// The strokes on the snare and the toms that a beat of a fill needs.
    private static let busyStrokes: Int = 2

    /// The strokes on the snare and the toms that a beat needs to make its row a fill.
    private static let keyStrokes: Int = 3

    /// The strokes on the toms that make a row a fill if a beat has so many more than the others usually have.
    private static let extraStrokes: Int = 2

    /// The strokes on the snare and the toms that a whole fill needs.
    private static let fillStrokes: Int = 4

    /// Two rows with at most this gap between them are one fill.
    private static let maximumGap: Int = Position.ticksPerQuarter

    /// The number of bars that a fill can touch without a comparison of these bars with each other.
    private static let surelyFillBars: Int = 3

    private let bars: [PracticeBar]

    private let beats: [[Beat]]

    /// Creates a finder for the given bars and the strokes in each of them.
    init(bars: [PracticeBar], notes: [ArraySlice<DrumNote>]) {
        self.bars = bars
        beats = zip(bars, notes).map { bar, notes in Self.beats(of: bar, notes: notes) }
    }

    /// Splits a bar into quarter notes; the last one can be shorter.
    private static func beats(of bar: PracticeBar, notes: ArraySlice<DrumNote>) -> [Beat] {
        let starts: StrideTo<Int> = stride(from: 0, to: bar.range.length, by: Position.ticksPerQuarter)
        return starts.map { offset in
            let start: Position = bar.range.lowerBound.advanced(by: offset)
            let end: Position = min(start.advanced(by: Position.ticksPerQuarter), bar.range.upperBound)
            let inside: [DrumNote] = notes.filter { note in
                (start..<end).contains(note.position.nearestSixtyFourth)
            }
            let groove: [DrumNote] = inside.filter { note in !note.instrument.lane.isAccentCymbal }
            let toms: [DrumNote] = inside.filter(\.instrument.lane.isTom)
            let hands: [DrumNote] = inside.filter { note in
                (note.instrument.lane == .snare || note.instrument.lane.isTom)
                    && note.velocity >= Self.minimumVelocity
            }
            let firstHand: Position = hands.first?.position.nearestSixtyFourth ?? start
            let handOffset: Int = bar.range.lowerBound.distance(to: firstHand)
            let beatOffset: Int = handOffset - handOffset % bar.timeSignature.ticksPerBeat
            return Beat(
                range: start..<end,
                pattern: BeatPattern(groove, from: start),
                patternWithoutKick: BeatPattern(
                    groove.filter { note in note.instrument.lane != .kick },
                    from: start
                ),
                handStart: max(start, bar.range.lowerBound.advanced(by: beatOffset)),
                handStrokes: hands.count,
                tomStrokes: toms.count
            )
        }
    }

    /// Returns the middle one of the given numbers in their order, the lower one of two, or 0 if there is none.
    private static func middle(_ numbers: [Int]) -> Int {
        numbers.isEmpty ? 0 : numbers.sorted()[(numbers.count - 1).half]
    }

    /// Returns the beat with the result of its comparison with the others.
    private static func compared(_ beat: Beat, with others: [Beat]) -> Beat {
        let alike: Int = others.count { other in
            other.similarity(to: beat) > Self.alikeShare
        }
        var beat: Beat = beat
        beat.differs = !others.isEmpty && Double(alike) < Double(others.count) * Self.differingShare
        beat.isBusy = beat.differs && beat.handStrokes >= Self.busyStrokes
        let usualToms: Int = Self.middle(others.map(\.tomStrokes))
        beat.isKey =
            beat.isBusy
            && (beat.handStrokes >= Self.keyStrokes || beat.tomStrokes >= usualToms + Self.extraStrokes)
        return beat
    }

    /// Adds a busy beat to the last row if it is near enough, or else starts a new row with it.
    private static func add(_ beat: Beat, to runs: inout [Run]) {
        guard beat.isBusy else {
            return
        }
        let gap: Int? = runs.last?.range.upperBound.distance(to: beat.range.lowerBound)
        if let last: Run = runs.last, let gap: Int, gap <= Self.maximumGap {
            runs[runs.count - 1] = Run(
                range: last.range.lowerBound..<beat.range.upperBound,
                hasKey: last.hasKey || beat.isKey,
                strokes: last.strokes + beat.handStrokes
            )
        } else {
            runs.append(
                Run(
                    range: beat.handStart..<beat.range.upperBound,
                    hasKey: beat.isKey,
                    strokes: beat.handStrokes
                )
            )
        }
    }

    /// Joins stretches that overlap; they must be in the order of their starts.
    private static func joined(_ ranges: [PositionRange]) -> [PositionRange] {
        ranges.reduce(into: []) { joined, range in
            if let last: PositionRange = joined.last, range.lowerBound < last.upperBound {
                joined[joined.count - 1] = last.lowerBound..<max(last.upperBound, range.upperBound)
            } else {
                joined.append(range)
            }
        }
    }

    /// Returns the fills within the given bars, which are those of a section.
    func fills(in section: Range<Int>) -> [PositionRange] {
        Self.joined(rows(in: section))
            .flatMap { row in
                let first: Int = bars.lastIndex(atOrBefore: row.lowerBound, by: \.range.lowerBound)
                let end: Int = bars.firstIndex(atOrAfter: row.upperBound, by: \.range.lowerBound)
                guard end - first > Self.surelyFillBars, first..<end != section else {
                    return [row]
                }
                return fills(in: first..<end).map { fill in fill.clamped(to: row) }
                    .filter { fill in !fill.isEmpty }
            }
    }

    /// Returns the rows of beats that differ from the others and have enough strokes for a fill.
    private func rows(in section: Range<Int>) -> [PositionRange] {
        var runs: [Run] = []
        var differing: Set<Position> = []
        for index: Int in section {
            let companions: [Int] = companions(of: index, in: section)
            for (number, beat): (Int, Beat) in beats[index].enumerated() {
                let result: Beat = Self.compared(beat, with: others(at: number, in: companions))
                if result.differs {
                    differing.insert(result.range.lowerBound)
                }
                Self.add(result, to: &runs)
            }
        }
        return runs.filter { run in run.hasKey && run.strokes >= Self.fillStrokes }
            .map { run in run.range.lowerBound..<end(of: run, differing: differing) }
    }

    /// Returns the beats with the given number in some bars.
    ///
    /// If no bar is long enough for it, the bars count as repeated.
    private func others(at number: Int, in companions: [Int]) -> [Beat] {
        let same: [Beat] = companions.compactMap { bar in
            beats[bar].indices.contains(number) ? beats[bar][number] : nil
        }
        return same.isEmpty ? companions.map { bar in beats[bar][number % beats[bar].count] } : same
    }

    /// Returns the indices of the bars that a bar is compared with.
    private func companions(of index: Int, in section: Range<Int>) -> [Int] {
        let near: Range<Int> = (index - Self.reach..<index + Self.reach + 1).clamped(to: section)
        guard near.count <= Self.minimumCompanions else {
            return near.filter { other in other != index }
        }
        return (index - Self.shortReach..<index + Self.shortReach + 1).clamped(to: bars.indices)
            .filter { other in other != index }
    }

    /// Returns the end of the bar if the rest of it differs as well, or else the end of the row.
    private func end(of run: Run, differing: Set<Position>) -> Position {
        let last: Position = run.range.upperBound.advanced(by: -1)
        let index: Int = bars.lastIndex(atOrBefore: last, by: \.range.lowerBound)
        let rest: [Beat] = beats[index].filter { beat in beat.range.lowerBound >= run.range.upperBound }
        return rest.allSatisfy { beat in differing.contains(beat.range.lowerBound) }
            ? bars[index].range.upperBound
            : run.range.upperBound
    }
}
