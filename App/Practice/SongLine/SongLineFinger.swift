import Foundation

/// What the fingers on the line of the song do.
enum SongLineFinger {
    /// It made bars repeat by resting.
    case holds(Holding)
    /// It shows another part of the song; the line showed this place in its middle before, and the finger was at a
    /// distance from the left edge.
    case looks(center: Double, x: Double)
    /// Two fingers make the bars wider or narrower; they had a distance when a bar had a width.
    case pinches(distance: Double, barWidth: Double)
    /// It pulls an end of the loop.
    case pulls(LoopGrip.Side, grip: LoopGrip, point: CGPoint)
    /// It has not moved yet.
    case rests(Resting)
    /// It moves through the song, which was at a place before; the finger was at a distance from the left edge.
    case scrubs(place: Double, x: Double)

    /// A finger that makes the bars under it repeat, and more of them when it moves on.
    struct Holding {
        /// How far the finger moves until it makes more bars repeat, in points.
        private static let looseness: Double = 7

        /// The bars.
        let hold: SongLineTouch.Hold
        /// The place of the finger.
        private(set) var point: CGPoint
        /// Tells whether the finger moved on after it rested.
        private(set) var isMoving: Bool = false

        /// The distance from the left edge at which the finger rested, in points.
        private let start: Double

        /// Starts to follow a finger that made some bars repeat at a place.
        init(_ hold: SongLineTouch.Hold, at point: CGPoint) {
            self.hold = hold
            self.point = point
            start = point.x
        }

        /// Follows the finger.
        mutating func move(to point: CGPoint) {
            self.point = point
            isMoving = isMoving || abs(point.x - start) >= Self.looseness
        }
    }

    /// A finger that has not moved far enough to tell its job.
    struct Resting {
        /// How far the finger moves until its direction counts, in points.
        private static let looseness: Double = 7
        /// How long the finger rests before it makes bars repeat, and how long before the line for them starts to grow,
        /// in seconds.
        private static let holdTime: TimeInterval = 0.42
        private static let growthDelay: TimeInterval = 0.11

        /// The place where the finger went down.
        let start: CGPoint
        /// What decides whether the finger takes an end of the loop, or nothing if the whole song repeats.
        let grip: LoopGrip?
        /// The bars that repeat if the finger keeps resting, or nothing where it cannot make a loop.
        let hold: SongLineTouch.Hold?
        /// How long the finger has rested, in seconds.
        var time: TimeInterval = 0

        /// The bars that repeat now because the finger rested long enough, or nothing before that.
        var heldBars: SongLineTouch.Hold? { time >= Self.holdTime ? hold : nil }

        /// How much of the line for these bars has grown out of the finger, from 0 to 1.
        private var growth: Double {
            let left: Double = 1 - (time - Self.growthDelay) / (Self.holdTime - Self.growthDelay)
            // The line slows down when it reaches the ends.
            return time > Self.growthDelay ? 1 - left * left : 0
        }

        /// Returns the left and the right end of the line that grows out of the finger until its bars repeat, in
        /// points, or nothing if none does.
        func growingLine(in camera: SongLineCamera) -> Range<Double>? {
            guard let bars: Range<Int> = hold?.bars, growth > 0 else {
                return nil
            }
            let left: Double = max(0, start.x - camera.x(of: Double(bars.lowerBound)))
            let right: Double = max(0, camera.x(of: Double(bars.upperBound)) - start.x)
            return start.x - left * growth..<start.x + right * growth
        }

        /// Tells whether the finger moves away from its place.
        func isLeft(at point: CGPoint) -> Bool {
            abs(point.x - start.x) >= Self.looseness
        }
    }
}
