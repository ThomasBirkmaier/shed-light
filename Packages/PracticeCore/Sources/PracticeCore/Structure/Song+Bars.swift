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
}
