/// A rectangle in a picture, in points from its upper left corner.
public struct Box: Equatable, Sendable {
    /// The distance of the box from the left edge of the picture.
    public let x: Double
    /// The distance of the box from the upper edge of the picture.
    public let y: Double
    /// The width of the box.
    public let width: Double
    /// The height of the box.
    public let height: Double

    /// Describes a rectangle.
    ///
    /// - Parameters:
    ///   - x: The distance of the box from the left edge of the picture.
    ///   - y: The distance of the box from the upper edge of the picture.
    ///   - width: The width of the box.
    ///   - height: The height of the box.
    public init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }
}
