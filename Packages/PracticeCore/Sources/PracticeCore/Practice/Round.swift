/// Everything that the player must know to play a loop once.
public struct Round: Hashable, Sendable {
    /// The stretches of the song that repeat, to play one after the other without a gap.
    public let ranges: [PositionRange]

    /// The place within these stretches at which the player starts; it plays from there to their end.
    public let start: Position

    /// The ratio of the tempo to the original one.
    public let tempoRatio: Double

    /// The number of clicks before the music starts, each as long as a beat at this place.
    public let countInBeats: Int
}
