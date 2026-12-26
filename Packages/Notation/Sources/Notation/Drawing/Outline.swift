/// The outline of a shape in a picture.
public enum Outline: Equatable, Sendable {
    /// A rectangle whose left and right corners are rounded with a radius each.
    case box(Box, leftRadius: Double, rightRadius: Double)
    /// The ellipse that fills a box, turned around its middle by an angle in radians.
    case ellipse(Box, tilt: Double)
    /// Straight lines from point to point.
    case line([Point], isClosed: Bool)
    /// A soft line from point to point that runs level at each of them.
    case wave([Point])

    /// The ellipse that fills a box.
    static func ellipse(_ box: Box) -> Self {
        .ellipse(box, tilt: 0)
    }

    /// A rectangle with sharp corners.
    static func box(_ box: Box) -> Self {
        .box(box, leftRadius: 0, rightRadius: 0)
    }

    /// A rectangle whose corners are all rounded with the same radius.
    static func box(_ box: Box, radius: Double) -> Self {
        .box(box, leftRadius: radius, rightRadius: radius)
    }
}
