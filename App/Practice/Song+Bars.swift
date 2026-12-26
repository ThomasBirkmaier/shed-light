import PracticeCore

extension Song {
    /// Returns the bars that a range of the song touches, by their indices in `practiceBars`.
    func practiceBarIndices(of range: PositionRange) -> ClosedRange<Int> {
        let first: Int = practiceBarIndex(at: range.lowerBound)
        let last: Int = practiceBarIndex(at: range.upperBound.advanced(by: -1))
        return first...max(first, last)
    }

    /// Returns the bars that show what a spot is about; for a change, these are the bars on both sides of it.
    func pictureBarIndices(of spot: Spot) -> ClosedRange<Int> {
        guard spot.kind == .transition else {
            return practiceBarIndices(of: spot.range)
        }
        let next: Int = practiceBarIndex(at: spot.range.lowerBound)
        return max(0, next - 1)...next
    }
}
