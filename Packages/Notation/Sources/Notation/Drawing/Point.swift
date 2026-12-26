/// A place in a picture, in points from its upper left corner.
public struct Point: Equatable, Sendable {
    /// The distance from the left edge.
    public let x: Double
    /// The distance from the upper edge.
    public let y: Double

    /// Describes a place.
    ///
    /// - Parameters:
    ///   - x: The distance from the left edge.
    ///   - y: The distance from the upper edge.
    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }
}
