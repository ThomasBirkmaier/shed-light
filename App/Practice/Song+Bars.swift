import PracticeCore

/// The bars of a song around a place in it.
extension Song {
    /// The length of the end of the song from which the music does not go on, in sixteenth notes.
    private static let endLength: Double = 0.05

    /// Tells whether nothing of the song is left after a place.
    func isOver(at place: Position) -> Bool { end.sixteenths - place.sixteenths < Self.endLength }

    /// Tells whether the pictures of two songs are the same, wherever the notes lie in the recordings.
    func looksLike(_ other: Song) -> Bool {
        score == other.score && practiceBars == other.practiceBars && sections == other.sections
            && spots == other.spots
    }

    /// Returns the bars that a range of the song touches, by their indices in `practiceBars`.
    func practiceBarIndices(of range: PositionRange) -> ClosedRange<Int> {
        let first: Int = practiceBarIndex(at: range.lowerBound)
        let last: Int = practiceBarIndex(at: range.upperBound.advanced(by: -1))
        return first...max(first, last)
    }

    /// Returns the number of the bar at a place, counted from the start of its section.
    func barNumber(at position: Position) -> Int {
        practiceBarIndex(at: position) - sections[sectionIndex(at: position)].bars.lowerBound + 1
    }

    /// Tells whether two places lie in the same beat.
    func isSameBeat(_ place: Position, _ other: Position) -> Bool {
        let bar: PracticeBar = practiceBars[practiceBarIndex(at: other)]
        let beat: Int = bar.timeSignature.ticksPerBeat
        let start: Position = bar.range.lowerBound
        return bar.range.contains(place)
            && start.distance(to: place) / beat == start.distance(to: other) / beat
    }
}
