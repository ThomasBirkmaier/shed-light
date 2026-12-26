/// Everything that the player must know to play a loop once.
public struct Round: Hashable, Sendable {
    /// The stretches of the song to play one after the other without a gap.
    public let ranges: [PositionRange]

    /// The tempo in percent of the original one.
    public let tempo: Int

    /// The number of clicks before the first stretch, each as long as a beat at its start.
    public let countInBeats: Int

    /// Tells whether the drums play along.
    public let playsDrums: Bool

    /// Tells whether the round plays again if the player gets no next one.
    public let repeats: Bool
}
