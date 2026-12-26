import PracticeCore

extension Song {
    /// Returns the bars that a range of the song touches, by their indices in `practiceBars`.
    func practiceBarIndices(of range: PositionRange) -> ClosedRange<Int> {
        let first: Int = practiceBarIndex(at: range.lowerBound)
        let last: Int = practiceBarIndex(at: range.upperBound.advanced(by: -1))
        return first...max(first, last)
    }
}
