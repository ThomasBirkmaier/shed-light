extension Song {
    /// The time signatures of the practice bars.
    private var practiceMeterChanges: [MeterChange] {
        Self.meterChanges(of: practiceBars.map { bar in (bar.range, bar.timeSignature) })
    }

    /// Returns a change for every bar that does not simply follow from the bar before.
    private static func meterChanges(
        of bars: [(range: PositionRange, signature: TimeSignature)]
    ) -> [MeterChange] {
        var changes: [MeterChange] = []
        var expected: TimeSignature?
        for bar: (range: PositionRange, signature: TimeSignature) in bars {
            if bar.signature != expected {
                changes.append(MeterChange(position: bar.range.lowerBound, timeSignature: bar.signature))
            }
            expected = bar.range.length == bar.signature.ticksPerBar ? bar.signature : nil
        }
        return changes
    }

    /// Returns the bars that the click counts and the stretches in which it announces the next section.
    ///
    /// The first bar of a section never announces the next one.
    public func clickGrid(announcing announcement: SectionAnnouncement) -> ClickGrid {
        switch announcement {
        case .asWritten:
            return ClickGrid(
                meterChanges: Self.meterChanges(of: bars.map { bar in (bar.range, bar.timeSignature) }),
                announcements: []
            )

        case .lastBars(let count):
            return ClickGrid(meterChanges: practiceMeterChanges, announcements: lastBars(count))

        case .silent:
            return ClickGrid(meterChanges: practiceMeterChanges, announcements: [])
        }
    }

    /// Returns the last bars of every section that another one follows.
    private func lastBars(_ count: Int) -> [PositionRange] {
        sections.dropLast().compactMap { section in
            let bars: ArraySlice<PracticeBar> = practiceBars[section.bars]
                .dropFirst()
                .suffix(max(count, 0))
            return bars.first.map { bar in bar.range.lowerBound..<section.range.upperBound }
        }
    }
}
