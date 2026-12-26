/// Everything that the player must know to play a loop once.
public struct Round: Hashable, Sendable {
    /// The stretches of the song to play one after the other without a gap.
    public let ranges: [PositionRange]

    /// The ratio of the tempo to the original one.
    public let tempoRatio: Double

    /// The number of clicks before the first stretch, each as long as a beat at its start.
    public let countInBeats: Int
}
