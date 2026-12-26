import Foundation

/// A spring that pulls the shape at the camera island to where it belongs, and takes the speed of a finger with it.
struct IslandSpring: Equatable {
    /// How fast the spring swings, in radians per second, and how much of a swing it swallows.
    private static let frequency: Double = 15.5
    private static let damping: Double = 0.8
    /// The longest step in seconds with which the way stays smooth.
    private static let longestStep: TimeInterval = 0.004
    /// The distance and the speed below which the shape has arrived.
    private static let smallestWay: Double = 0.002
    private static let smallestSpeed: Double = 0.03

    /// How far the shape is open, from 0 to 1.
    private(set) var place: Double = 0
    /// How fast the shape opens, in ways per second.
    var speed: Double = 0
    /// Where the shape goes: 0 or 1.
    var goal: Double = 0

    /// Tells whether the shape has arrived.
    var isAtRest: Bool { place == goal && speed == 0 }

    /// Moves the shape on.
    ///
    /// - Parameter time: The time since the last step in seconds.
    mutating func advance(by time: TimeInterval) {
        var left: TimeInterval = time
        while left > 0 {
            let step: TimeInterval = min(Self.longestStep, left)
            let pull: Double = -Self.frequency * Self.frequency * (place - goal)
            let brake: Double = -(Self.damping + Self.damping) * Self.frequency * speed
            speed += (pull + brake) * step
            place += speed * step
            left -= step
        }
        if abs(place - goal) < Self.smallestWay, abs(speed) < Self.smallestSpeed {
            stand(at: goal)
        }
    }

    /// Puts the shape somewhere at once.
    mutating func stand(at place: Double) {
        self.place = place
        speed = 0
    }
}
