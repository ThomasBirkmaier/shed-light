/// What stands in a bar whose hits are hidden, so that a drummer learns the order of the bars.
public struct Caption: Equatable, Sendable {
    /// The name or the number of the bar.
    public let text: String
    /// The color of the ground under the text.
    public let tint: Tint

    /// Describes what stands in a bar.
    ///
    /// - Parameters:
    ///   - text: The name or the number of the bar.
    ///   - tint: The color of the ground under the text.
    public init(text: String, tint: Tint) {
        self.text = text
        self.tint = tint
    }
}
