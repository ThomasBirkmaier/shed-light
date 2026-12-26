/// A short text in a picture.
public struct Label: Equatable, Sendable {
    /// How bold a text is, with the number that fonts use for it.
    public enum Weight: Int, Sendable {
        /// For what a reader needs only at times.
        case regular = 400
        /// For what a reader looks for first.
        case semibold = 600
    }

    /// The width of a letter as a share of the size of the text, with some room for wide letters.
    private static let letterShare: Double = 0.6
    /// What takes the place of the letters that have no room.
    private static let ellipsis: Character = "…"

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

    /// The size with which a text fits into a width.
    static func size(of text: String, in width: Double) -> Double {
        max(0, width) / Double(max(text.count, 1)) / letterShare
    }

    /// As much of a text as a width has room for, or nothing if not even a letter fits.
    static func shorten(_ text: String, size: Double, to width: Double) -> String? {
        let count = Int(max(0, width) / size / letterShare + Timing.tolerance)
        guard count > 0 else {
            return nil
        }
        return text.count > count ? String(text.prefix(count - 1)) + String(ellipsis) : text
    }
}
