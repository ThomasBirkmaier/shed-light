extension Array where Element == DrumNote {
    /// Returns the strokes in the given stretch; the strokes must be in the order of their positions.
    func inside(_ range: PositionRange) -> ArraySlice<DrumNote> {
        let start: Int = firstIndex(atOrAfter: range.lowerBound, by: \.position)
        return self[start..<firstIndex(atOrAfter: range.upperBound, by: \.position)]
    }
}
