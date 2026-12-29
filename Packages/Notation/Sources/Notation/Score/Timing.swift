/// The precision with which times are compared.
enum Timing {
    /// The largest difference in sixteenth notes at which two times count as the same.
    ///
    /// Times that fall on triplets have no exact value, so a comparison without it could miss by a hair.
    static let tolerance: Double = 0.001
    /// The time in sixteenth notes from which two hits on one line stand apart; a faster double hit is one moment.
    ///
    /// A drummer can play a roll in sixty-fourth notes. The two hits of a flam and those of two hands that mean the
    /// same time follow each other faster.
    static let doubleHit: Double = 0.24
    /// The longest time in sixteenth notes between a grace note and the hit that it belongs to.
    static let graceNote: Double = 0.26
    /// The length of a sixty-fourth note in sixteenth notes.
    private static let sixtyFourth: Double = 0.25

    /// The place that a drummer counts a hit to: the nearest sixty-fourth note.
    static func place(of position: Double) -> Double {
        (position / sixtyFourth).rounded() * sixtyFourth
    }

    /// Whether a hit comes so shortly before the end of a beat or of a bar that it has no room in it.
    static func isAtEnd(_ position: Double, before end: Double) -> Bool {
        end - position < sixtyFourth - tolerance
    }

    /// Whether a hit belongs to a stretch of time, whose end belongs to the next one.
    ///
    /// A drummer often strikes a little early, so a hit just before a bar line belongs to the bar after it.
    static func isInside(_ position: Double, of range: Range<Double>) -> Bool {
        let place = place(of: position)
        return place >= self.place(of: range.lowerBound) && place < self.place(of: range.upperBound)
    }

    /// Whether two stretches of time share more than a moment.
    static func overlap(_ first: Range<Double>, _ second: Range<Double>) -> Bool {
        first.lowerBound < second.upperBound - tolerance && first.upperBound > second.lowerBound + tolerance
    }
}
