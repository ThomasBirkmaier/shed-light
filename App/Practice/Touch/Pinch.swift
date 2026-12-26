import CoreGraphics

/// Two fingers that make a picture larger or smaller.
struct Pinch {
    /// The smallest distance that counts, in points.
    private static let leastDistance: Double = 30

    /// The distance between the fingers in points.
    let distance: Double
    /// The middle between them, as a distance from the left edge in points.
    let x: Double

    /// Measures two fingers.
    init(_ first: CGPoint, _ second: CGPoint) {
        distance = max(Self.leastDistance, hypot(first.x - second.x, first.y - second.y))
        x = (first.x + second.x).half
    }
}
