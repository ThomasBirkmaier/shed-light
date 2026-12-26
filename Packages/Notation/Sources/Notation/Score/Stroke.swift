/// One hit on a drum.
public struct Stroke: Equatable, Sendable {
    /// The time of the hit, in sixteenth notes from the start of the song.
    public let position: Double
    /// The drum that is hit.
    public let drum: Drum
    /// How hard the drum is hit, from 1 to 127.
    public let velocity: Int

    /// Describes a hit.
    ///
    /// - Parameters:
    ///   - position: The time of the hit, in sixteenth notes from the start of the song.
    ///   - drum: The drum that is hit.
    ///   - velocity: How hard the drum is hit, from 1 to 127.
    public init(position: Double, drum: Drum, velocity: Int) {
        self.position = position
        self.drum = drum
        self.velocity = velocity
    }
}
