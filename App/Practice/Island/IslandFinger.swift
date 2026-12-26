import Foundation

/// A finger that pulls the shape out of the camera island or pushes it back.
struct IslandFinger {
    /// How far a finger pulls for the whole way, in points.
    private static let way: Double = 178
    /// How far a finger moves before it is no tap, in points.
    private static let tapReach: Double = 6
    /// How far the shape gives way beyond its end, and how fast it gets there.
    private static let overshoot: Double = 0.05
    private static let stiffness: Double = 2
    /// The speed in points per second from which the direction decides where the shape goes.
    private static let swipeSpeed: Double = 250
    /// The time in seconds after which a finger that rests has no speed.
    private static let restingTime: TimeInterval = 0.08
    /// How far a closed shape has to be open to go on, and how far an open one to come back.
    private static let openShare: Double = 0.3
    private static let closedShare: Double = 0.7
    /// The least time between two places of the finger in seconds.
    private static let leastTime: TimeInterval = 0.001

    /// How far the shape was open when the finger came down.
    private let start: Double
    /// Tells whether the shape was open or on its way there.
    private let wasOpen: Bool
    /// The way of the finger away from the edge in points, and the longest one.
    private var distance: Double = 0
    private var longestDistance: Double = 0
    /// The time of the last place of the finger.
    private var time: TimeInterval
    /// The speed of the finger away from the edge in points per second.
    private var pointSpeed: Double = 0

    /// Tells whether the finger has moved.
    private var isPulling: Bool { longestDistance >= Self.tapReach }

    /// How far the finger opens the shape, or nothing as long as it does not move.
    var place: Double? {
        guard isPulling else {
            return nil
        }
        let wanted: Double = start + distance / Self.way
        guard wanted > 1 else {
            return max(0, wanted)
        }
        return 1 + (1 - exp(-(wanted - 1) * Self.stiffness)) * Self.overshoot
    }

    /// Starts to follow a finger.
    ///
    /// - Parameters:
    ///   - place: How far the shape is open.
    ///   - isOpen: Whether it is open or on its way there.
    ///   - time: The time at which the finger came down.
    init(from place: Double, isOpen: Bool, time: TimeInterval) {
        start = place
        wasOpen = isOpen
        self.time = time
    }

    /// Follows the finger.
    ///
    /// - Parameters:
    ///   - distance: The way of the finger away from the edge since it came down, in points.
    ///   - time: The time at which it is there.
    mutating func move(to distance: Double, at time: TimeInterval) {
        let current: Double = (distance - self.distance) / max(Self.leastTime, time - self.time)
        pointSpeed = (pointSpeed + current).half
        self.distance = distance
        longestDistance = max(longestDistance, abs(distance))
        self.time = time
    }

    /// Returns where the shape goes after the finger left it, and how fast it moves, in ways per second.
    func end(at time: TimeInterval) -> (isOpen: Bool, speed: Double) {
        guard let place: Double else {
            return (!wasOpen, 0)
        }
        let speed: Double = time - self.time < Self.restingTime ? pointSpeed : 0
        let isOpen: Bool =
            abs(speed) > Self.swipeSpeed
            ? speed > 0 : place > (wasOpen ? Self.closedShare : Self.openShare)
        return (isOpen, speed / Self.way)
    }
}
