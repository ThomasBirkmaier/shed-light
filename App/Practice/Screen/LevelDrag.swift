import CoreFoundation

/// A finger that changes a loudness along its bar.
struct LevelDrag {
    /// How far a finger moves at least from silence to the full loudness, in points.
    private static let shortestWay: Double = 140

    /// The loudness from which the finger started.
    private let start: Double
    /// The way that the finger had already made when it started to count, so that the loudness does not jump.
    private let startWay: CGSize
    /// Tells whether the bar stands, so that up is louder.
    private let isUpright: Bool

    /// Starts to follow a finger.
    ///
    /// - Parameters:
    ///   - level: The loudness from which the finger starts.
    ///   - way: The way that the finger has already made.
    ///   - isUpright: Whether the bar stands.
    init(from level: SoundLevel, after way: CGSize, isUpright: Bool) {
        start = level.value
        startWay = way
        self.isUpright = isUpright
    }

    /// Returns the loudness after the finger has made some way from the place where it came down.
    ///
    /// - Parameters:
    ///   - way: The way.
    ///   - length: The length of the bar in points.
    /// - Returns: The loudness, which is never muted.
    func level(after way: CGSize, onBarOfLength length: Double) -> SoundLevel {
        let change: Double = isUpright ? startWay.height - way.height : way.width - startWay.width
        return SoundLevel(value: (start + change / max(Self.shortestWay, length)).clamped(to: 0...1))
    }
}
