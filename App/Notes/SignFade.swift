import Foundation

/// How the sign for the start goes away when the song starts, and comes back when it stops.
struct SignFade {
    /// How long the sign needs to come and to go, in seconds.
    private static let arrivalTime: TimeInterval = 0.26
    private static let leaveTime: TimeInterval = 0.16
    /// How much larger the sign gets while it goes, as a share of its size.
    private static let growth: Double = 0.12

    /// How much of the sign shows, from 0 to 1.
    private(set) var share: Double = 1

    /// The size of the sign as a share of its usual size.
    var size: Double { 1 + Self.growth * (1 - share) }

    /// Moves on by one frame.
    ///
    /// - Parameters:
    ///   - isShown: Whether the sign has to show.
    ///   - interval: The time since the frame before.
    ///   - hasMotion: Whether the sign moves instead of jumping.
    mutating func follow(isShown: Bool, after interval: TimeInterval, hasMotion: Bool) {
        let step: Double = isShown ? interval / Self.arrivalTime : -interval / Self.leaveTime
        share = hasMotion ? (share + step).clamped(to: 0...1) : isShown ? 1 : 0
    }
}
