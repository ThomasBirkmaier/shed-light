/// A song without its recording.
public struct Song: Hashable, Sendable {
    /// Ticks of one quarter note.
    public var ticksPerQuarter: Int
    /// Where the song ends, at most 24 hours after its start.
    public var endTick: Int
    /// Tempo changes in the order of their ticks; the first stands at tick 0.
    public var tempoChanges: [TempoChange]
    /// What the click counts.
    public var click: ClickTrack
    /// Strokes in the order of their ticks.
    public var drumHits: [DrumHit]
    /// Tick 0 sounds together with this second of the recording.
    ///
    /// Up to 24 hours to either side are possible. There is silence before and after the recording.
    public var bandOffsetSeconds: Double

    /// Creates a song.
    public init(
        ticksPerQuarter: Int,
        endTick: Int,
        tempoChanges: [TempoChange],
        click: ClickTrack,
        drumHits: [DrumHit],
        bandOffsetSeconds: Double = 0
    ) {
        self.ticksPerQuarter = ticksPerQuarter
        self.endTick = endTick
        self.tempoChanges = tempoChanges
        self.click = click
        self.drumHits = drumHits
        self.bandOffsetSeconds = bandOffsetSeconds
    }
}
