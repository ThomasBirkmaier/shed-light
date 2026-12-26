/// One stroke of the drum part.
public struct DrumHit: Hashable, Sendable {
    /// When the stroke sounds.
    public var tick: Int
    /// What is hit.
    public var drum: Drum
    /// How hard, 1 to 127.
    public var velocity: Int

    /// Creates a stroke.
    public init(tick: Int, drum: Drum, velocity: Int) {
        self.tick = tick
        self.drum = drum
        self.velocity = velocity
    }
}
