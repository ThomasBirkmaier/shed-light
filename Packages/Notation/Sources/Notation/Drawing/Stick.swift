/// The sign for the time that plays: a drum stick with its tip at the top.
///
/// It looks the same over the notes and over every other picture of the song.
public enum Stick: Sendable {
    /// The width of the stick in points.
    private static let width: Double = 2
    /// The size of its tip in points.
    private static let tipWidth: Double = 5.4
    private static let tipHeight: Double = 8.4

    /// Draws the stick.
    ///
    /// - Parameters:
    ///   - x: The middle of the stick, in points from the left.
    ///   - top: The upper end in points from the top.
    ///   - bottom: The lower end in points from the top.
    /// - Returns: The marks, which all have the color of the ink.
    public static func marks(atX x: Double, from top: Double, to bottom: Double) -> [Mark] {
        let tip = Box(x: x - tipWidth.half, y: top, width: tipWidth, height: tipHeight)
        let start = top + tipHeight.half
        let shaft = Box(x: x - width.half, y: start, width: width, height: max(0, bottom - start))
        return [.fill(.box(shaft), Palette.now), .fill(.ellipse(tip), Palette.now)]
    }
}
