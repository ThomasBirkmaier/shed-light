/// From a tick on, quarter notes have another length.
public struct TempoChange: Hashable, Sendable {
    /// Where the tempo starts.
    public var tick: Int
    /// The length of a quarter note at the original tempo, 1 to 16 777 215.
    public var microsecondsPerQuarter: Int

    /// Creates a tempo change.
    public init(tick: Int, microsecondsPerQuarter: Int) {
        self.tick = tick
        self.microsecondsPerQuarter = microsecondsPerQuarter
    }
}
