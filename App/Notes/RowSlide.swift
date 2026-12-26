import Foundation

/// The short way of the rows when the next one takes the place of the present one.
struct RowSlide {
    /// How long the change takes, in seconds.
    private static let duration: TimeInterval = 0.32

    /// The time on the clock of the display at which the change starts.
    let start: TimeInterval
    /// The distance in points from the entry of the new row to its place.
    let distance: CGFloat

    /// Returns how far the new row still is from its place at a time, in points.
    func shift(at time: TimeInterval) -> CGFloat {
        let rest: Double = 1 - min(max((time - start) / Self.duration, 0), 1)
        // The rows start fast and arrive slowly.
        return distance * rest * rest * rest
    }
}
