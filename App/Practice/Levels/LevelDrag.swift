/// A finger that changes a loudness along its bar.
struct LevelDrag {
    /// How far a finger moves from silence to the full loudness, in points.
    ///
    /// It is the same for each bar and at each speed, so that a drummer gets a feeling for it, and long enough to hit
    /// a single percent.
    private static let fullWay: Double = 280
    /// The steps between silence and the full loudness.
    private static let stepCount: Double = 100

    /// The loudness from which the finger started.
    private let start: Double

    /// Starts to follow a finger from a loudness.
    init(from level: SoundLevel) {
        start = level.value
    }

    /// Returns the loudness, which is never muted, after the finger has moved along the bar by some points.
    func level(after way: Double) -> SoundLevel {
        let value: Double = (start + way / Self.fullWay).clamped(to: 0...1)
        return SoundLevel(value: (value * Self.stepCount).rounded() / Self.stepCount)
    }
}
