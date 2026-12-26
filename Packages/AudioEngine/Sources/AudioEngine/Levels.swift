/// The levels of the parts; 0 is silent, 1 is the level of the source, 4 the most.
public struct Levels: Hashable, Sendable {
    /// The recording of the band.
    public var band: Double
    /// The recording of the drums.
    public var drums: Double
    /// All clicks.
    public var click: Double

    /// Creates levels; the defaults leave room for the sum.
    public init(band: Double = 0.7, drums: Double = 0.7, click: Double = 0.7) {
        self.band = band
        self.drums = drums
        self.click = click
    }
}
