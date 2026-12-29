/// The sign for the bars that repeat: one line above them.
///
/// It looks the same over the notes and over every other picture of the song. Its ends are what a finger takes to
/// change the bars.
public enum LoopLine: Sendable {
    /// What the bars below a line do.
    public enum State: Sendable {
        /// They repeat now.
        case repeats
        /// They neither repeat nor wait, but a touch brings them back.
        case rests
        /// They repeat again as soon as others do not.
        case waits
    }

    /// The height of the line in points.
    private static let height: Double = 3
    /// The shortest line in points that a drummer can see.
    private static let shortest: Double = 1
    /// How much of the color of the ink a line has whose bars rest or wait.
    private static let restingOpacity: Double = 0.3
    private static let waitingOpacity: Double = 0.6

    /// Draws the line.
    ///
    /// An end that lies beyond the limits is flat, so that the line seems to go on there.
    ///
    /// - Parameters:
    ///   - range: The left and the right end in points.
    ///   - y: The middle of the line in points from the top.
    ///   - limits: The part of the picture that can show the line, in points from the left.
    ///   - state: What the bars do; the line is pale unless they repeat.
    /// - Returns: The marks, which have the color of the ink.
    public static func marks(
        over range: Range<Double>,
        y: Double,
        within limits: ClosedRange<Double>,
        state: State
    ) -> [Mark] {
        let left = max(range.lowerBound, limits.lowerBound)
        let right = min(range.upperBound, limits.upperBound)
        guard right - left >= shortest else {
            return []
        }
        let radius = min(height, right - left).half
        let line = Outline.box(
            Box(x: left, y: y - height.half, width: right - left, height: height),
            leftRadius: range.lowerBound < limits.lowerBound ? 0 : radius,
            rightRadius: range.upperBound > limits.upperBound ? 0 : radius
        )
        return [.fill(line, Palette.now.opacity(opacity(in: state)))]
    }

    /// Returns how much of the color of the ink a line has.
    private static func opacity(in state: State) -> Double {
        switch state {
        case .repeats:
            1

        case .rests:
            restingOpacity

        case .waits:
            waitingOpacity
        }
    }
}
