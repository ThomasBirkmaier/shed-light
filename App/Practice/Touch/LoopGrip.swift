/// Finds out which end of a loop a finger takes.
///
/// All measures are points.
struct LoopGrip {
    /// An end of the bars that repeat.
    enum Side {
        /// The end at the last bar.
        case end
        /// The end at the first bar.
        case start

        /// The number of bar lines from this end to the next one outside the loop.
        var step: Int { self == .start ? -1 : 1 }
        /// The direction out of the loop, which is negative to the left.
        var direction: Double { self == .start ? -1 : 1 }

        /// Returns how far a finger can still go away from the loop.
        ///
        /// - Parameters:
        ///   - x: The place of the finger.
        ///   - screen: The left and the right edge of the screen.
        /// - Returns: The way.
        func room(at x: Double, on screen: ClosedRange<Double>) -> Double {
            self == .start ? x - screen.lowerBound : screen.upperBound - x
        }
    }

    /// How far a finger can miss an end on the side of the loop, at most and as a share of the loop.
    private static let innerReach: Double = 22
    private static let innerShare: Double = 0.33
    /// How far inside an end a finger still takes it if it goes out of the loop.
    private static let outwardReach: Double = 44

    /// The left and the right end of the loop.
    let ends: Range<Double>
    /// How far a finger can miss an end on the outer side.
    let outerReach: Double

    /// Returns the end that a finger takes with every way that it goes.
    ///
    /// - Parameter x: The distance at which the finger came down from the left edge.
    /// - Returns: The end, or nothing if none is in reach.
    func side(at x: Double) -> Side? {
        let inside: Double = min(Self.innerReach, ends.length * Self.innerShare)
        if x > ends.lowerBound - outerReach, x < ends.lowerBound + inside {
            return .start
        }
        return x < ends.upperBound + outerReach && x > ends.upperBound - inside ? .end : nil
    }

    /// Returns the end that a finger takes when it moves to the side: out of the loop, it can start farther inside.
    ///
    /// - Parameters:
    ///   - x: The distance at which the finger came down from the left edge.
    ///   - way: How far it moved to the right, or to the left if it is negative.
    /// - Returns: The end, or nothing if none is in reach.
    func side(at x: Double, movingBy way: Double) -> Side? {
        let inside: Double = min(Self.outwardReach, ends.length.half)
        let outward: Side? =
            !ends.contains(x)
            ? nil
            : way < 0 && x <= ends.lowerBound + inside
                ? .start : way > 0 && x >= ends.upperBound - inside ? .end : nil
        return side(at: x) ?? outward
    }
}
