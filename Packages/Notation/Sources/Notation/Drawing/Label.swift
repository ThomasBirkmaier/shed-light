/// A short text in a picture.
public struct Label: Equatable, Sendable {
    /// How bold a text is, with the number that fonts use for it.
    public enum Weight: Int, Sendable {
        /// For what a reader looks for first.
        case black = 900
        /// For names.
        case bold = 700
        /// For what a reader needs only at times.
        case semibold = 600
    }

    /// The text.
    public let text: String
    /// The place where the baseline of the text starts.
    public let origin: Point
    /// The size of the font in points.
    public let size: Double
    /// How bold the text is.
    public let weight: Weight
    /// The color of the text.
    public let tint: Tint
}
