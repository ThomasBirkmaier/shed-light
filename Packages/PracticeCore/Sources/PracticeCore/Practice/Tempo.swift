/// The tempos that the app can play, in percent of the original tempo.
public enum Tempo: Sendable {
    /// The slowest and the fastest tempo.
    public static let supported: ClosedRange<Int> = 30...120

    /// The original tempo.
    public static let original: Int = 100

    /// The distance between two tempos when the drummer or the app goes one step.
    public static let step: Int = 5

    /// The tempo of a place on its own from which practising goes on with more of the song.
    static let enoughForFill: Int = 90

    /// The tempo of the first try at a fill or a loop.
    static let firstTry: Int = 70

    /// The slowest tempo of the first try at a place within its riff.
    static let firstRiff: Int = 80

    /// Returns the supported tempo that is nearest to the given one.
    static func supported(_ tempo: Int) -> Int {
        tempo.clamped(to: Self.supported)
    }
}
