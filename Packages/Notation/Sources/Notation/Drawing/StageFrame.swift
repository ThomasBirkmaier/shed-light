/// What lies over the notes on a stage: the line above the bars that repeat, the veil over the bars beside them, and
/// the stick at the time that plays.
///
/// It looks the same in every style. All places count in points from the upper left corner of the notes.
public struct StageFrame: Sendable {
    /// The middle of the line, and the upper edge of the veil.
    private static let lineMiddle: Double = 9
    /// How much higher a pale line lies if other bars repeat at the same place.
    private static let lift: Double = 7
    /// The height of the thin line on which a finger marks bars.
    private static let stripHeight: Double = 1
    /// How much of a line stays at an edge of the notes if its bars are out of view.
    private static let stubLength: Double = 12
    /// The space between an end of the bars that repeat and the veil beside it.
    private static let veilSpace: Double = 1
    private static let veilOpacity: Double = 0.74

    /// The height at the top of the notes for the line, the names of the sections and the numbers of the beats.
    public static let headHeight: Double = RowGeometry.headHeight
    /// The upper end of the stick.
    private static let stickTop: Double = 32

    /// The left and the right edge of the notes.
    let limits: ClosedRange<Double>
    /// The height of the notes.
    let height: Double

    /// Describes the notes.
    ///
    /// - Parameters:
    ///   - limits: The left and the right edge of the notes.
    ///   - height: The height of the notes.
    public init(limits: ClosedRange<Double>, height: Double) {
        self.limits = limits
        self.height = height
    }

    /// Draws the thin line over the whole width on which a finger marks bars.
    ///
    /// - Parameter x: The place where the notes start beside the names of the drums.
    /// - Returns: The marks.
    public func strip(from x: Double) -> [Mark] {
        let y = Self.lineMiddle - Self.stripHeight.half
        let line = Box(x: x, y: y, width: max(0, limits.upperBound - x), height: Self.stripHeight)
        return [.fill(.box(line), Palette.hairline)]
    }

    /// Draws the line above the bars that repeat.
    ///
    /// - Parameter loop: The left and the right end of these bars.
    /// - Returns: The marks.
    public func line(over loop: Range<Double>) -> [Mark] {
        LoopLine.marks(over: loop, y: Self.lineMiddle, within: limits, state: .repeats)
    }

    /// Draws the pale line above bars that do not repeat and that a touch can bring back.
    ///
    /// If these bars are out of view, a short piece at the edge on their side tells where they are.
    ///
    /// - Parameters:
    ///   - loop: The left and the right end of these bars.
    ///   - x: The place where the notes start beside the names of the drums.
    ///   - isLifted: Whether other bars repeat at the same place, so that the line lies higher than theirs.
    ///   - isWaiting: Whether these bars repeat again as soon as the others do not, so that the line is less pale.
    /// - Returns: The marks.
    public func restingLine(
        over loop: Range<Double>,
        from x: Double,
        isLifted: Bool,
        isWaiting: Bool
    ) -> [Mark] {
        let first = min(loop.lowerBound, limits.upperBound - Self.stubLength)
        let last = max(loop.upperBound, x + Self.stubLength)
        return LoopLine.marks(
            over: first..<last,
            y: Self.lineMiddle - (isLifted ? Self.lift : 0),
            within: x...limits.upperBound,
            state: isWaiting ? .waits : .rests
        )
    }

    /// The places of the veils to both sides of the bars that repeat.
    ///
    /// - Parameter loop: The left and the right end of these bars.
    /// - Returns: The places of all veils that are in view.
    public func veils(beside loop: Range<Double>) -> [Mark] {
        let start = (loop.lowerBound - Self.veilSpace).clamped(to: limits)
        let end = (loop.upperBound + Self.veilSpace).clamped(to: limits)
        return [limits.lowerBound...start, end...limits.upperBound].filter { side in
            side.upperBound - side.lowerBound > 1
        }
        .map { side in
            let box = Box(
                x: side.lowerBound,
                y: Self.lineMiddle,
                width: side.upperBound - side.lowerBound,
                height: height - Self.lineMiddle
            )
            return .fill(.box(box), Palette.stage.opacity(Self.veilOpacity))
        }
    }

    /// Draws the stick.
    ///
    /// - Parameter x: The place of the time that plays.
    /// - Returns: The marks.
    public func stick(atX x: Double) -> [Mark] {
        Stick.marks(atX: x, from: Self.stickTop, to: height)
    }
}
