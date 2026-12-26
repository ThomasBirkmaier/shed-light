/// The tempos that the app can play.
///
/// One ratio holds for every tempo of a song, so its changes of the tempo stay in proportion.
enum Tempo {
    /// The ratio of the original tempo.
    static let original: Double = 1

    /// The slowest and the fastest tempo as a ratio to the original one.
    static let supportedRatios: ClosedRange<Double> = 0.3...1.2

    /// The slower tempo that the app offers until the drummer has chosen one.
    static let firstSlowRatio: Double = 0.8

    /// The distance between two stops in quarter notes per minute.
    static let step: Int = 5

    /// The distance to the original tempo, in quarter notes per minute, up to which a stop would only be in the way.
    static let nearestStop: Int = 2
}
