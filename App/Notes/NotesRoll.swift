import Foundation

/// Notes that roll on for a while after a finger has left them.
struct NotesRoll {
    /// The time in seconds in which the largest part of the way is done, as in the lists of the system.
    private static let timeConstant: Double = 0.5
    /// The fastest notes in points per second.
    private static let highestSpeed: Double = 6_000
    /// The speed from which the notes roll on, the one below which they stand, and the one below which a drummer takes
    /// them for standing.
    private static let startSpeed: Double = 60
    private static let endSpeed: Double = 40
    private static let calmSpeed: Double = 200
    /// How long a finger rests to let go of notes that stand, in seconds.
    private static let restTime: TimeInterval = 0.06

    /// The distance of the last place to which a finger or the roll moves the song from its end, in sixteenth notes.
    static let endSpace: Double = 0.02

    /// The speed in points per second; a positive one moves the notes to the right.
    private var speed: Double

    /// Tells whether the notes stand.
    var isOver: Bool { abs(speed) < Self.endSpeed }

    /// Tells whether the notes roll so fast that a finger can only mean to stop them.
    var isFast: Bool { abs(speed) > Self.calmSpeed }

    /// Lets the notes roll, or returns nothing if they stand.
    ///
    /// - Parameters:
    ///   - speed: The speed of the finger in points per second.
    ///   - time: How long the finger rested before it left the notes, in seconds.
    init?(speed: Double, restingFor time: TimeInterval) {
        guard time < Self.restTime, abs(speed) > Self.startSpeed else {
            return nil
        }
        self.speed = speed.clamped(to: -Self.highestSpeed...Self.highestSpeed)
    }

    /// Goes on and returns how far the notes move, in points.
    mutating func roll(for time: TimeInterval) -> Double {
        let old: Double = speed
        speed *= exp(-time / Self.timeConstant)
        return (old - speed) * Self.timeConstant
    }
}
