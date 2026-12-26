import CoreFoundation

extension Bubble {
    /// The number of bars with which the ring is full.
    private static let fullBarCount: Double = 16

    /// Shows how many bars a finger makes repeat.
    init(barCount: Int, point: CGPoint) {
        self.init(
            value: String(barCount),
            name: barCount == 1 ? "bar" : "bars",
            share: Double(barCount) / Self.fullBarCount,
            point: point
        )
    }
}
