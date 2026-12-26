/// The kind of a place that is worth practising.
public enum SpotKind: String, Codable, Sendable {
    /// Strokes that stand out from the groove around them.
    case fill

    /// Whole bars that the drummer chose.
    case loop

    /// The line between two sections without a fill before it.
    case transition
}
