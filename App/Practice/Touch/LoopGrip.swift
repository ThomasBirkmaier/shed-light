/// Finds out which end of a loop a finger takes, and moves that end with the finger.
///
/// A finger beside an end takes it too, and the end keeps its distance at first: it must not jump to a finger that has
/// hardly moved. The notes and the line of the song work the same way. All measures are points.
struct LoopGrip {
    /// An end of the bars that repeat.
    enum Side {
        /// The end at the last bar.
        case end
        /// The end at the first bar.
        case start
    }

    /// How far a finger can miss an end on the side of the loop.
    private static let innerReach: Double = 22
    /// How far a finger moves until the end is right under it.
    private static let wayToEnd: Double = 80

    /// The left and the right end of the loop when the finger went down.
    let ends: Range<Double>
    /// How far a finger can miss an end on the outer side.
    let outerReach: Double
    /// The distance from the left edge at which the finger went down.
    let start: Double

    /// Tells whether the finger went down on the loop or near one of its ends.
    var isNearLoop: Bool {
        start > ends.lowerBound - outerReach && start < ends.upperBound + outerReach
    }

    /// Returns the end that a finger takes when it moves on.
    ///
    /// If both ends are in reach, the finger takes the one on the side to which it goes.
    ///
    /// - Parameter x: The distance of the finger from the left edge.
    /// - Returns: The end, or nothing if none was in reach.
    func side(movingTo x: Double) -> Side? {
        guard isNearLoop else {
            return nil
        }
        let takesStart: Bool = start < ends.lowerBound + Self.innerReach
        let takesEnd: Bool = start > ends.upperBound - Self.innerReach
        if takesStart, takesEnd {
            return x < start ? .start : .end
        }
        return takesStart ? .start : takesEnd ? .end : nil
    }

    /// Returns the place to which a finger moves an end.
    ///
    /// - Parameters:
    ///   - side: The end.
    ///   - x: The distance of the finger from the left edge.
    /// - Returns: The distance of the end from the left edge.
    func place(of side: Side, fingerAt x: Double) -> Double {
        let miss: Double = start - (side == .start ? ends.lowerBound : ends.upperBound)
        return x - miss * max(0, 1 - abs(x - start) / Self.wayToEnd)
    }
}
