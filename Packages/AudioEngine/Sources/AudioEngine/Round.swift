/// Tick ranges that play one after the other without a gap.
public struct Round: Hashable, Sendable {
    /// Chosen by the app; a position names it while the round plays.
    public var identifier: UInt64
    /// Ranges within the song; each lasts at least 0.05 s at the original tempo.
    public var ranges: [Range<Int>]
    /// 1 is the original tempo, 0.5 half of it; 0.25 to 1.5.
    public var rate: Double
    /// Beats counted in before the round, 0 to 16.
    public var countInBeats: Int
    /// Whether the drum part sounds.
    public var playsDrums: Bool
    /// Whether the round starts again when it ends and no next round is set.
    public var repeats: Bool

    /// Creates a round.
    public init(
        identifier: UInt64,
        ranges: [Range<Int>],
        rate: Double = 1,
        countInBeats: Int = 0,
        playsDrums: Bool = true,
        repeats: Bool = false
    ) {
        self.identifier = identifier
        self.ranges = ranges
        self.rate = rate
        self.countInBeats = countInBeats
        self.playsDrums = playsDrums
        self.repeats = repeats
    }
}
