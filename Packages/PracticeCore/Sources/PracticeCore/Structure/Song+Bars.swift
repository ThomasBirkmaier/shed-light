extension Song {
    /// Returns the practice bars that the given stretch of the song touches.
    func bars(in range: PositionRange) -> Range<Int> {
        let last: Position = max(range.upperBound.advanced(by: -1), range.lowerBound)
        return practiceBarIndex(at: range.lowerBound)..<practiceBarIndex(at: last) + 1
    }

    /// Returns the stretch of the song that the given practice bars cover, or nothing if the song has none of them.
    func range(of bars: Range<Int>) -> PositionRange? {
        let own: ArraySlice<PracticeBar> = practiceBars[bars.clamped(to: practiceBars.indices)]
        guard let first: PracticeBar = own.first, let last: PracticeBar = own.last else {
            return nil
        }
        return first.range.lowerBound..<last.range.upperBound
    }

    /// Returns the stretches of the given practice bars without long rests.
    ///
    /// Of a long rest only the last bar stays, unless the bars hold no stroke at all.
    func rangesWithoutRests(of bars: Range<Int>) -> [PositionRange] {
        let clamped: [Range<Int>] = rests.map { rest in rest.clamped(to: bars) }
        guard !clamped.contains(bars) else {
            return [range(of: bars)].compactMap(\.self)
        }
        var played: [Range<Int>] = []
        var start: Int = bars.lowerBound
        for rest: Range<Int> in clamped where rest.count >= Self.minimumRestBars {
            played.append(start..<rest.lowerBound)
            start = rest.upperBound - 1
        }
        return (played + [start..<bars.upperBound]).compactMap(range)
    }
}
