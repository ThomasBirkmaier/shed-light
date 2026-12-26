/// A tempo that holds from its position to the next tempo change.
public struct TempoChange: Hashable, Sendable {
    /// The tempo that holds until a song names its first one: 120 quarter notes per minute.
    public static let standard: Self = .init(position: .zero, microsecondsPerQuarter: standardMicroseconds)

    /// The lengths of a quarter note that a song can use, from 1,000 down to 4 quarter notes per minute.
    public static let supportedMicrosecondsPerQuarter: ClosedRange<Int> = 60_000...15_000_000

    private static let standardMicroseconds: Int = 500_000

    private static let microsecondsPerMinute: Double = 60_000_000

    private static let microsecondsPerSecond: Double = 1_000_000

    /// The place where the tempo starts to hold.
    public let position: Position

    /// The length of a quarter note in microseconds.
    public let microsecondsPerQuarter: Int

    /// The number of quarter notes per minute.
    public var beatsPerMinute: Double { Self.microsecondsPerMinute / Double(microsecondsPerQuarter) }

    /// The length of a tick in seconds.
    var secondsPerTick: Double {
        Double(microsecondsPerQuarter) / Self.microsecondsPerSecond / Double(Position.ticksPerQuarter)
    }

    /// Creates a tempo change; a length outside the supported ones becomes the nearest supported one.
    public init(position: Position, microsecondsPerQuarter: Int) {
        self.position = position
        self.microsecondsPerQuarter = microsecondsPerQuarter.clamped(to: Self.supportedMicrosecondsPerQuarter)
    }
}
