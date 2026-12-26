/// The bars of a song, once with the time signatures of the MIDI file and once as a drummer counts them.
struct BarGrid: Hashable {
    /// The bars with the time signatures of the MIDI file.
    let bars: [Bar]

    /// The bars that a drummer counts.
    ///
    /// No bar reaches over the start of a section.
    let practiceBars: [PracticeBar]

    /// Creates the bars up to the given place, which lies in the last bar or at its end.
    ///
    /// A row of single quarter notes becomes bars with as many quarter notes as the bar before the row, and starts
    /// again at every given section start.
    init(meterChanges: [MeterChange], end: Position, sectionStarts: (Self) -> Set<Position>) {
        let fileBars: [Bar] = Self.bars(meterChanges: meterChanges, end: end)
        let starts: Set<Position> = sectionStarts(Self(bars: fileBars, practiceBars: []))
        self.init(bars: fileBars, practiceBars: Self.practiceBars(from: fileBars, sectionStarts: starts))
    }

    private init(bars: [Bar], practiceBars: [PracticeBar]) {
        self.bars = bars
        self.practiceBars = practiceBars
    }

    /// Returns at least one bar, and further ones until they reach the given place.
    private static func bars(meterChanges: [MeterChange], end: Position) -> [Bar] {
        var result: [Bar] = []
        var start: Position = .zero
        for (index, change): (Int, MeterChange) in meterChanges.enumerated() {
            let next: Position = meterChanges.dropFirst(index + 1).first?.position ?? .maximum
            let limit: Position = min(next, max(end, Position(ticks: 1)))
            while start < limit {
                let signature: TimeSignature = change.timeSignature
                let full: Position = start.advanced(by: signature.ticksPerBar)
                let range: PositionRange = start..<min(full, next)
                result.append(Bar(number: result.count + 1, range: range, timeSignature: signature))
                start = range.upperBound
            }
        }
        return result
    }

    /// Joins every row of single quarter notes to ordinary bars.
    private static func practiceBars(from bars: [Bar], sectionStarts: Set<Position>) -> [PracticeBar] {
        var result: [PracticeBar] = []
        var index: Int = 0
        while index < bars.count {
            let first: Bar = bars[index]
            guard first.timeSignature.isSingleQuarter else {
                result.append(
                    PracticeBar(
                        number: first.number,
                        range: first.range,
                        timeSignature: first.timeSignature,
                        joinsQuarterBars: false
                    )
                )
                index += 1
                continue
            }
            let row: ArraySlice<Bar> = bars[index...].prefix(while: \.timeSignature.isSingleQuarter)
            let model: Bar? = index > 0 ? bars[index - 1] : bars.dropFirst(row.endIndex).first
            result += Self.joined(row, like: model?.timeSignature ?? .standard, sectionStarts: sectionStarts)
            index = row.endIndex
        }
        return result
    }

    /// Joins a row of single quarter notes to bars that are as long as those of the given time signature.
    private static func joined(
        _ row: ArraySlice<Bar>,
        like model: TimeSignature,
        sectionStarts: Set<Position>
    ) -> [PracticeBar] {
        let quarters: Int = max(model.ticksPerBar.nearestQuotient(dividedBy: Position.ticksPerQuarter), 1)
        var groups: [[Bar]] = []
        for bar: Bar in row {
            let startsSection: Bool = sectionStarts.contains(bar.range.lowerBound)
            if let last: [Bar] = groups.last, last.count < quarters, !startsSection {
                groups[groups.count - 1] = last + [bar]
            } else {
                groups.append([bar])
            }
        }
        return groups.compactMap { group in
            guard let first: Bar = group.first, let last: Bar = group.last else {
                return nil
            }
            return PracticeBar(
                number: first.number,
                range: first.range.lowerBound..<last.range.upperBound,
                timeSignature: TimeSignature(quarters: group.count),
                joinsQuarterBars: true
            )
        }
    }

    /// Returns the start or the end of a bar, whichever is nearer to the given place.
    static func nearestBarLine(to position: Position, in bars: [Bar]) -> Position {
        let range: PositionRange = bars[bars.lastIndex(atOrBefore: position, by: \.range.lowerBound)].range
        let toStart: Int = range.lowerBound.distance(to: position)
        return toStart <= position.distance(to: range.upperBound) ? range.lowerBound : range.upperBound
    }
}
