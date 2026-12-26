/// Random numbers that are the same in each run, by the rule of Knuth's MMIX.
struct Noise {
    /// The factor and the summand of the rule.
    private static let factor: UInt64 = 6_364_136_223_846_793_005
    private static let summand: UInt64 = 1_442_695_040_888_963_407
    /// The number of high bits of the state that make a number, because the low ones are less random.
    private static let bitCount: Int = 24

    /// The state; each start gives other numbers.
    var state: UInt64

    /// Returns the next number between -1 and 1.
    mutating func next() -> Float {
        state = state &* Self.factor &+ Self.summand
        return Float(state >> (UInt64.bitWidth - Self.bitCount)) / Float(1 << (Self.bitCount - 1)) - 1
    }
}
