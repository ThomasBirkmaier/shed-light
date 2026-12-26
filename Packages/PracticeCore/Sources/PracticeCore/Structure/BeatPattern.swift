/// The strokes of a stretch of music, reduced to what makes two stretches sound alike.
struct BeatPattern: Hashable {
    /// One number for each stroke, in rising order.
    ///
    /// It holds the lane and the rounded place.
    private let codes: [Int]

    /// The number of strokes.
    var count: Int { codes.count }

    /// Creates the pattern of the given strokes, measured from the given place.
    init(_ notes: some Sequence<DrumNote>, from start: Position) {
        let lanes: Int = DrumLane.fromLowToHigh.count
        let different: Set<Int> = Set(
            notes.map { note in
                let step: Int = start.distance(to: note.position)
                    .nearestQuotient(dividedBy: Position.ticksPerSixtyFourth)
                return step * lanes + (DrumLane.fromLowToHigh.firstIndex(of: note.instrument.lane) ?? 0)
            }
        )
        self.init(codes: different.sorted())
    }

    private init(codes: [Int]) {
        self.codes = codes
    }

    /// Returns the share of strokes that both patterns have among all their strokes, from 0 to 1.
    ///
    /// Two empty patterns are alike.
    func similarity(to other: Self) -> Double {
        guard self != other else {
            return 1
        }
        var (left, right): (Int, Int) = (0, 0)
        var shared: Int = 0
        while left < codes.count, right < other.codes.count {
            let (mine, theirs): (Int, Int) = (codes[left], other.codes[right])
            shared += mine == theirs ? 1 : 0
            left += mine <= theirs ? 1 : 0
            right += theirs <= mine ? 1 : 0
        }
        return Double(shared) / Double(codes.count + other.codes.count - shared)
    }
}
