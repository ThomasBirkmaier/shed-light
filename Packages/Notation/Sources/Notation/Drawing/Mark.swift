/// One step of drawing a picture; a later mark covers an earlier one.
public enum Mark: Equatable, Sendable {
    /// A shape that is filled with a color.
    case fill(Outline, Tint)
    /// A short text.
    case label(Label)
    /// The line along a shape, with a width in points and with round ends and corners.
    case stroke(Outline, Tint, width: Double)
}
