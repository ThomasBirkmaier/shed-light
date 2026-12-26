/// A song without its recordings.
public struct Song: Hashable, Sendable {
    /// Ticks of one quarter note.
    public var ticksPerQuarter: Int
    /// Where the song ends, at most 24 hours after its start.
    public var endTick: Int
    /// Tempo changes in the order of their ticks; the first stands at tick 0.
    public var tempoChanges: [TempoChange]
    /// What the click counts.
    public var click: ClickTrack
    /// The ticks of the drum strokes, in their order.
    ///
    /// They make no sound: they tell where the recordings have strokes that have to stay sharp when
    /// the song plays slower or faster.
    public var strokeTicks: [Int]
    /// Tick 0 sounds together with this second of both recordings.
    ///
    /// Up to 24 hours to either side are possible. There is silence before and after a recording.
    public var bandOffsetSeconds: Double

    /// Creates a song.
    public init(
        ticksPerQuarter: Int,
        endTick: Int,
        tempoChanges: [TempoChange],
        click: ClickTrack,
        strokeTicks: [Int],
        bandOffsetSeconds: Double = 0
    ) {
        self.ticksPerQuarter = ticksPerQuarter
        self.endTick = endTick
        self.tempoChanges = tempoChanges
        self.click = click
        self.strokeTicks = strokeTicks
        self.bandOffsetSeconds = bandOffsetSeconds
    }
}
