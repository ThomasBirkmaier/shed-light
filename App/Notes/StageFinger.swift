import Foundation

/// What the fingers on the stage do; every place and every direction has one job.
enum StageFinger {
    /// It marks bars on the line above the notes.
    case marks(Marking)
    /// It moves the notes to the side.
    case moves(Moving)
    /// Two fingers make the notes larger or smaller, or one of them is left.
    case pinches(Pinch)
    /// It has not moved yet.
    case rests(Resting)
    /// It makes the notes larger or smaller.
    case zooms(Zooming)

    /// A finger on the line above the notes, which marks bars.
    struct Marking {
        /// How far the finger moves to the side until it marks bars, in points.
        private static let looseness: Double = 8
        /// How far it moves down until it changes the size of the notes instead, in points, and how many times farther
        /// than to the side.
        private static let downWay: Double = 12
        private static let downShare: Double = 1.5

        /// The place where the finger went down.
        let start: CGPoint
        /// The place of the finger.
        var point: CGPoint
        /// What the finger does, or nothing if it only taps or misses the ends of the loop.
        var job: NotesLine.Job?
        /// Tells whether the finger has moved to the side, so that it does not tap.
        var hasMoved: Bool = false
        /// The indices of the marked bars, or nothing if there are none.
        var bars: Range<Int>?
        /// How long the finger has rested at an edge of the stage, in seconds.
        var edgeTime: TimeInterval = 0

        /// Tells whether the finger marks bars at its present place.
        var isMarking: Bool { hasMoved || abs(point.x - start.x) >= Self.looseness }

        /// Tells whether the finger went down into the notes before it marked anything.
        var isZooming: Bool {
            let way: Double = point.y - start.y
            return !hasMoved && way > Self.downWay && way > abs(point.x - start.x) * Self.downShare
        }
    }

    /// A finger that moves the notes to the side.
    struct Moving {
        /// How much of the speed comes from the time before the last step.
        private static let inertia: Double = 0.6
        /// The shortest time between two steps in seconds.
        private static let leastTime: TimeInterval = 0.001

        /// The distance of the finger from the left edge in points.
        private(set) var x: Double
        /// The time of the last step.
        private(set) var time: TimeInterval
        /// The speed of the finger in points per second, which is 0 before the first step.
        private(set) var speed: Double = 0

        /// Starts to follow a finger.
        init(x: Double, time: TimeInterval) {
            self.x = x
            self.time = time
        }

        /// Follows the finger and returns how far it moved to the right, in points.
        mutating func move(to x: Double, at time: TimeInterval) -> Double {
            let way: Double = x - self.x
            let duration: TimeInterval = max(Self.leastTime, time - self.time)
            let step: Double = way / duration
            speed = speed == 0 ? step : speed * Self.inertia + step * (1 - Self.inertia)
            self.x = x
            self.time = time
            return way
        }
    }

    /// A finger that has not moved far enough to tell its job.
    struct Resting {
        /// How far the finger moves until its direction counts, in points.
        private static let looseness: Double = 9

        /// The place where the finger went down.
        let start: CGPoint
        /// Tells whether the finger stopped notes that rolled, so that it is no tap.
        let stopsRoll: Bool

        /// Returns what the finger does after it moved to a place, or nothing if that is still open.
        func finger(at point: CGPoint, time: TimeInterval) -> StageFinger? {
            let side: Double = abs(point.x - start.x)
            let height: Double = abs(point.y - start.y)
            guard hypot(side, height) >= Self.looseness else {
                return nil
            }
            return side > height
                ? .moves(Moving(x: point.x, time: time)) : .zooms(Zooming(start: start, y: point.y))
        }
    }

    /// A finger that makes the notes larger or smaller.
    struct Zooming {
        /// How far the finger moves to the side until it moves the notes instead, in points, and how many times farther
        /// than up or down.
        private static let turnWay: Double = 24
        private static let turnShare: Double = 2.5
        /// The way up or down in points after which the finger cannot mean anything else.
        private static let certainWay: Double = 40

        /// The place from which the finger moved up or down.
        let start: CGPoint
        /// The height at which the finger is now, as a distance from the upper edge in points.
        private(set) var y: Double
        /// Tells whether the finger has moved up or down so far that it cannot mean anything else.
        private var isCertain: Bool = false

        /// Starts to follow a finger that came down at a place and is now at a height.
        init(start: CGPoint, y: Double) {
            self.start = start
            self.y = y
        }

        /// Tells whether the finger moves the notes instead after it went on to a place.
        ///
        /// A thumb often comes down in a curve, so its first points can lead into a wrong direction.
        func turnsAside(at point: CGPoint) -> Bool {
            let side: Double = abs(point.x - start.x)
            return !isCertain && side > Self.turnWay && side > abs(point.y - start.y) * Self.turnShare
        }

        /// Follows the finger and returns how far it moved up, in points.
        mutating func move(to y: Double) -> Double {
            let way: Double = self.y - y
            self.y = y
            isCertain = isCertain || abs(y - start.y) > Self.certainWay
            return way
        }
    }
}
