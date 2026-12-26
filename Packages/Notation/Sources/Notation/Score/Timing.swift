/// The precision with which times are compared.
enum Timing {
    /// The largest difference in sixteenth notes at which two times count as the same.
    ///
    /// Times that fall on triplets have no exact value, so a comparison without it could miss by a hair.
    static let tolerance: Double = 0.001

    /// Whether a time belongs to a stretch of time, whose end belongs to the next one.
    static func isInside(_ position: Double, of range: Range<Double>) -> Bool {
        position >= range.lowerBound - tolerance && position < range.upperBound - tolerance
    }

    /// The last time that surely belongs to a stretch of time.
    static func lastMoment(of range: Range<Double>) -> Double {
        range.upperBound - tolerance - tolerance
    }

    /// Whether two stretches of time share more than a moment.
    static func overlap(_ first: Range<Double>, _ second: Range<Double>) -> Bool {
        first.lowerBound < second.upperBound - tolerance && first.upperBound > second.lowerBound + tolerance
    }
}
