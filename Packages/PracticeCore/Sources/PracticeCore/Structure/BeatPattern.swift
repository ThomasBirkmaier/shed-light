/// The strokes of a stretch of music, reduced to what makes two stretches sound alike.
struct BeatPattern: Hashable {
    /// The distance between the codes of two lanes, which no stroke is away from the start of its stretch.
    private static let laneWidth: Int = Position.maximum.ticks

    /// One number for each stroke, in rising order.
    ///
    /// It holds the lane and the exact place, because a rounded one would tell strokes apart that only an edge of the
    /// grid divides.
    private let codes: [Int]

    /// The number of strokes.
    var count: Int { codes.count }

    /// Creates the pattern of the given strokes, measured from the given place.
    init(_ notes: some Sequence<DrumNote>, from start: Position) {
        codes =
            notes.map { note in
                let lane: Int = DrumLane.fromLowToHigh.firstIndex(of: note.instrument.lane) ?? 0
                return lane * Self.laneWidth + start.distance(to: note.position)
            }
            .sorted()
            .reduce(into: []) { codes, code in
                if !Self.match(codes.last ?? .min, code) {
                    codes.append(code)
                }
            }
    }

    /// Tells whether two strokes count as struck at one place; the first one is not later than the second.
    private static func match(_ first: Int, _ second: Int) -> Bool {
        first > second - Position.ticksPerSixtyFourth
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
            let isShared: Bool = Self.match(min(mine, theirs), max(mine, theirs))
            shared += isShared ? 1 : 0
            left += isShared || mine < theirs ? 1 : 0
            right += isShared || theirs < mine ? 1 : 0
        }
        return Double(shared) / Double(codes.count + other.codes.count - shared)
    }
}
