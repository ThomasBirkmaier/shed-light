/// The sound of one kind of click.
struct ClickVoice: Codable, Equatable {
    /// The pitches that a drummer can choose, in hertz.
    static let pitches: ClosedRange<Double> = 300...3_000

    /// The click on the first beat of a bar in a new installation: the high one.
    static let firstBeat: Self = .init(timbre: .wood, pitch: firstPitch, level: firstLevel)
    /// The click on the other beats in a new installation.
    static let otherBeats: Self = .init(timbre: .wood, pitch: otherPitch, level: otherLevel)

    /// The pitch on the first beat of a bar in a new installation.
    private static let firstPitch: Double = 1_900
    /// The loudness on the first beat of a bar in a new installation.
    private static let firstLevel: Double = 0.9
    /// The pitch on the other beats in a new installation.
    private static let otherPitch: Double = 1_150
    /// The loudness on the other beats in a new installation.
    private static let otherLevel: Double = 0.65

    /// What the click sounds like.
    var timbre: ClickTimbre
    /// The pitch in hertz.
    var pitch: Double
    /// The loudness from 0 to 1.
    var level: Double
}
