/// Where a placement of the strokes comes from.
public enum PlacementSource: String, Codable, Sendable {
    /// The drummer moved the strokes by hand.
    case byHand

    /// A comparison of the recording with the strokes found their place.
    case measured

    /// A comparison did not find the strokes in the recording.
    case notFound

    /// Nobody has compared the recording with the strokes yet.
    case unmeasured

    /// A comparison found a likely place, but others are nearly as likely.
    case unsure
}
