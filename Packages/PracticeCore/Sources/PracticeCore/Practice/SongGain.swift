/// The gain with which the recordings of a song play.
public enum SongGain: Sendable {
    /// The gains in decibels that a song can have.
    public static let supportedDecibels: ClosedRange<Double> = -mostDecibels...mostDecibels

    /// The gain in decibels of recordings that play as they are.
    static let unchanged: Double = 0

    private static let mostDecibels: Double = 24

    /// Returns the nearest gain that a song can have, or nothing if there is no number.
    static func supported(_ decibels: Double?) -> Double? {
        decibels.flatMap { gain in
            gain.isNaN ? nil : min(max(gain, -mostDecibels), mostDecibels)
        }
    }
}
