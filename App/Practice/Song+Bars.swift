import PracticeCore

/// Places in a song as numbers of bars from its start, such as 2.5 for the middle of the third bar.
///
/// All bars are equally wide in the pictures of the whole song, however many beats they have.
extension Song {
    /// Returns the bars that a range of the song touches, by their indices in `practiceBars`.
    func practiceBarIndices(of range: PositionRange) -> ClosedRange<Int> {
        let first: Int = practiceBarIndex(at: range.lowerBound)
        let last: Int = practiceBarIndex(at: range.upperBound.advanced(by: -1))
        return first...max(first, last)
    }

    /// Returns the number of bars from the start of the song to a place.
    func barPlace(of position: Position) -> Double {
        guard position < end else {
            return Double(practiceBars.count)
        }
        let index: Int = practiceBarIndex(at: position)
        let range: PositionRange = practiceBars[index].range
        let length: Int = range.lowerBound.distance(to: range.upperBound)
        return Double(index) + Double(range.lowerBound.distance(to: position)) / Double(max(length, 1))
    }

    /// Tells whether two places lie in the same beat.
    func isSameBeat(_ place: Position, _ other: Position) -> Bool {
        let bar: PracticeBar = practiceBars[practiceBarIndex(at: other)]
        let beat: Int = bar.timeSignature.ticksPerBeat
        let start: Position = bar.range.lowerBound
        return bar.range.contains(place)
            && start.distance(to: place) / beat == start.distance(to: other) / beat
    }

    /// Returns the place of a range of the song, in bars from the start of the song.
    func barPlaces(of range: PositionRange) -> Range<Double> {
        barPlace(of: range.lowerBound)..<barPlace(of: range.upperBound)
    }

    /// Returns the place at a number of bars from the start of the song, or the nearest one within it.
    func position(atBarPlace place: Double) -> Position {
        let index: Int = .init(place.clamped(to: 0...Double(practiceBars.count - 1)))
        let range: PositionRange = practiceBars[index].range
        let length: Int = range.lowerBound.distance(to: range.upperBound)
        let share: Double = (place - Double(index)).clamped(to: 0...1)
        return range.lowerBound.advanced(by: Int((share * Double(length)).rounded()))
    }
}
