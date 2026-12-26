extension Array where Element == DrumNote {
    /// Returns the strokes in the given stretch; the strokes must be in the order of their positions.
    func inside(_ range: PositionRange) -> ArraySlice<DrumNote> { slice(of: range, by: \.position) }

    /// Returns the strokes that a listener counts to the given stretch.
    ///
    /// A drummer often strikes a little early, so a stroke just before a bar line belongs to the bar after it.
    func counted(in range: PositionRange) -> ArraySlice<DrumNote> {
        slice(of: range, by: \.position.nearestSixtyFourth)
    }

    /// Returns the strokes whose place lies in the given stretch.
    private func slice(of range: PositionRange, by place: (DrumNote) -> Position) -> ArraySlice<DrumNote> {
        let start: Int = firstIndex(atOrAfter: range.lowerBound, by: place)
        return self[start..<firstIndex(atOrAfter: range.upperBound, by: place)]
    }
}
