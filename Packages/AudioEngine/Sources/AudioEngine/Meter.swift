/// From a tick on, bars have another length.
///
/// A meter always starts a new bar, also where it cuts the bar before it short.
public struct Meter: Hashable, Sendable {
    /// Where the meter starts.
    public var tick: Int
    /// The number of beats in a bar, 1 to 255.
    public var numerator: Int
    /// The note value of a beat: 1, 2, 4, 8, 16, 32 or 64.
    public var denominator: Int

    /// Creates a meter.
    public init(tick: Int, numerator: Int, denominator: Int) {
        self.tick = tick
        self.numerator = numerator
        self.denominator = denominator
    }
}
