/// Where everything stands in the moving picture of a gesture.
struct GestureMotion {
    /// The length of one turn in seconds.
    static let period: Double = 2.2
    /// The part of a turn that says the most if nothing may move.
    static let still: Double = 0.5

    /// How much of a resting finger is left between two taps.
    private static let restingOpacity: Double = 0.15
    /// The parts of a turn in which a finger comes down for a tap and leaves again.
    private static let tapStart: Range<Double> = 0.3..<0.4
    private static let tapEnd: Range<Double> = 0.6..<1
    /// The parts of a turn in which a finger appears, moves and disappears.
    private static let fingerStart: Range<Double> = 0.15..<0.25
    private static let way: Range<Double> = 0.25..<0.7
    private static let fingerEnd: Range<Double> = 0.7..<0.85
    /// The part of a turn in which a line grows.
    private static let growth: Range<Double> = 0.2..<0.55
    /// The factor of the usual curve that is slower at both ends.
    private static let steepness: Double = 3

    /// The part of the turn that is over, from 0 to 1.
    let phase: Double

    /// How much of a finger that taps is there, from 0 to 1.
    var tap: Double {
        Self.restingOpacity + (1 - Self.restingOpacity) * (share(of: Self.tapStart) - share(of: Self.tapEnd))
    }

    /// How much of a finger that moves is there, from 0 to 1.
    var drag: Double { share(of: Self.fingerStart) - share(of: Self.fingerEnd) }

    /// How far a moving finger is on its way, from 0 to 1.
    var place: Double { share(of: Self.way) }

    /// How much of a growing line is there, from 0 to 1.
    var length: Double { share(of: Self.growth) }

    /// Creates the picture after some time.
    ///
    /// - Parameter time: The time in seconds, or nothing if nothing may move.
    init(after time: Double?) {
        phase = time.map { time in (time / Self.period).truncatingRemainder(dividingBy: 1) } ?? Self.still
    }

    /// Returns how much of a part of the turn is over, from 0 to 1, slower at both ends.
    private func share(of part: Range<Double>) -> Double {
        let share: Double = ((phase - part.lowerBound) / part.length).clamped(to: 0...1)
        return share * share * (Self.steepness - share - share)
    }
}
