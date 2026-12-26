import CoreFoundation

extension Bubble {
    /// The number of bars with which the ring is full.
    private static let fullBarCount: Double = 16

    /// The full loudness as the number that the drummer reads.
    private static let fullLoudness: Double = 100

    /// Shows how many bars a finger makes repeat.
    init(barCount: Int, point: CGPoint) {
        self.init(
            value: String(barCount),
            name: barCount == 1 ? "bar" : "bars",
            share: Double(barCount) / Self.fullBarCount,
            isMuted: false,
            point: point
        )
    }

    /// Shows how loud a part of the sound is; a silent one keeps its number, because that is what comes back.
    init(of level: SoundLevel, name: String, point: CGPoint) {
        self.init(
            value: String(Int((level.value * Self.fullLoudness).rounded())),
            name: name,
            share: level.heard,
            isMuted: level.isMuted,
            point: point
        )
    }
}
