/// The sign for the bars that repeat: one line above them.
///
/// It looks the same over the notes and over every other picture of the song. Its ends are what a finger takes to
/// change the bars.
public enum LoopLine {
    /// The height of the line in points.
    private static let height: Double = 3
    /// The shortest line in points that a drummer can see.
    private static let shortest: Double = 1
    /// How much of the color of the ink a line has whose bars do not repeat now.
    private static let restingOpacity: Double = 0.3

    /// Draws the line.
    ///
    /// An end that lies beyond the limits is flat, so that the line seems to go on there.
    ///
    /// - Parameters:
    ///   - range: The left and the right end in points.
    ///   - y: The middle of the line in points from the top.
    ///   - limits: The part of the picture that can show the line, in points from the left.
    ///   - isResting: Whether the bars do not repeat now, so that the line is pale.
    /// - Returns: The marks, which have the color of the ink.
    public static func marks(
        over range: Range<Double>,
        y: Double,
        within limits: ClosedRange<Double>,
        isResting: Bool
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
        return [.fill(line, isResting ? Palette.now.opacity(restingOpacity) : Palette.now)]
    }
}
