import Foundation

/// A finger on the bar of a value: it only looks at the value, taps, or moves along the bar.
///
/// The start of a movement decides: a finger that first moves across the bar changes nothing for as long as it lies
/// there, because the drummer meant something else.
struct ValueFinger {
    /// What the finger does.
    private enum Intent {
        case change
        case look
        case other
    }

    /// A place along the bar at which the finger stopped.
    private struct Stop {
        /// The place in points from where the finger came down.
        let place: Double
        /// The time at which it got there, or left again.
        let time: TimeInterval
    }

    /// How far a finger usually moves before its direction counts, in points.
    static let usualReach: Double = 6
    /// The longest time of a tap in seconds; a finger that stays longer only looks.
    static let tapTime: TimeInterval = 0.35
    /// How far a finger that rests trembles, in points, and how long it stays at least, in seconds.
    private static let restReach: Double = 1.5
    private static let restTime: TimeInterval = 0.12
    /// How far a finger rolls while it lifts, in points, and how long that takes, in seconds.
    private static let liftReach: Double = 9
    private static let liftTime: TimeInterval = 0.12

    /// How far the finger moves before its direction counts, in points.
    private let reach: Double
    /// Tells whether the bar stands, so that up is more.
    private let isUpright: Bool
    /// The time at which the finger came down.
    private let startTime: TimeInterval
    /// What the finger does.
    private var intent: Intent = .look
    /// The place at which the finger began to change the value, so that a slow one does not make it jump.
    private var startPlace: Double = 0
    /// The time at which the finger began to change the value.
    private var changeTime: TimeInterval = 0
    /// The present place, without the trembling.
    private var stop: Stop
    /// The place at which the finger rested last, with the time at which it left.
    private var rest: Stop?

    /// The way along the bar since the finger began to change the value, or nothing as long as it does not.
    ///
    /// To the right or up is more.
    var way: Double? { intent == .change ? stop.place - startPlace : nil }

    /// Tells whether the finger still lies where it came down.
    var isResting: Bool { intent == .look }

    /// Starts to follow a finger.
    ///
    /// - Parameters:
    ///   - time: The time at which the finger came down.
    ///   - isUpright: Whether the bar stands, so that up is more.
    ///   - reach: How far the finger moves before its direction counts, in points. It has to be the way of the finger
    ///     before the app hears of it, if that is longer than usual, or else the value begins with a jump.
    init(at time: TimeInterval, isUpright: Bool, reach: Double) {
        startTime = time
        self.reach = reach
        self.isUpright = isUpright
        stop = Stop(place: 0, time: time)
    }

    /// Follows the finger.
    ///
    /// - Parameters:
    ///   - way: The way of the finger since it came down.
    ///   - time: The time at which it is there.
    mutating func move(by way: CGSize, at time: TimeInterval) {
        let along: Double = isUpright ? -way.height : way.width
        let across: Double = isUpright ? way.width : way.height
        if intent == .look, hypot(along, across) >= reach {
            intent = abs(along) > abs(across) ? .change : .other
            // A fast finger is far away already when the app hears of it for the first time, and that way counts too.
            startPlace = min(max(along, -reach), reach)
            changeTime = time
            leaveStop(for: along, at: time)
        } else if abs(along - stop.place) > Self.restReach {
            leaveStop(for: along, at: time)
        }
    }

    /// Goes to another place, and remembers the one before if the finger rested there.
    private mutating func leaveStop(for place: Double, at time: TimeInterval) {
        if time - stop.time >= Self.restTime {
            rest = Stop(place: stop.place, time: time)
        }
        stop = Stop(place: place, time: time)
    }

    /// Returns the way after the finger left, or nothing if it changed no value.
    ///
    /// A finger rolls while it lifts, so a small way at the end does not count if the finger had come to rest before.
    func lastWay(at time: TimeInterval) -> Double? {
        guard let way: Double else {
            return nil
        }
        guard let rest: Stop, time - rest.time <= Self.liftTime,
            abs(stop.place - rest.place) <= Self.liftReach
        else {
            return way
        }
        // A finger that rested before it began to change the value only looked at it.
        return rest.time <= changeTime ? 0 : rest.place - startPlace
    }

    /// Tells whether the finger only tapped, if it leaves now.
    func isTap(at time: TimeInterval) -> Bool {
        intent == .look && time - startTime <= Self.tapTime
    }
}
