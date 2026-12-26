/// The levels of the parts; 0 is silent, 1 is the level of the source, 4 the most.
public struct Levels: Hashable, Sendable {
    /// The most that the recordings can get louder or quieter, in decibels.
    private static let mostGain: Double = 24

    /// The values that `songGainDecibels` can take.
    public static let songGainRange: ClosedRange<Double> = -mostGain...mostGain

    /// The recording of the band.
    public var band: Double
    /// The recording of the drums.
    public var drums: Double
    /// All clicks.
    public var click: Double
    /// How much louder than its level each recording plays, within `songGainRange`.
    ///
    /// It belongs to the song, while the levels belong to the way of practising.
    /// `SongLoudness.suggestedGain` gives a value that makes songs equally loud.
    public var songGainDecibels: Double

    /// Creates levels; the defaults leave room for the sum.
    public init(
        band: Double = 0.7,
        drums: Double = 0.7,
        click: Double = 0.7,
        songGainDecibels: Double = 0
    ) {
        self.band = band
        self.drums = drums
        self.click = click
        self.songGainDecibels = songGainDecibels
    }
}
