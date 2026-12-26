/// A single stroke on the drum kit.
public struct DrumNote: Hashable, Sendable {
    /// The strengths that a stroke can have.
    public static let supportedVelocities: ClosedRange<UInt8> = 1...127

    /// The place of the stroke in the song.
    public let position: Position

    /// The instrument that is struck.
    public let instrument: DrumInstrument

    /// The strength of the stroke from 1 to 127.
    public let velocity: UInt8

    /// Creates a stroke; a strength that is not supported becomes the nearest one.
    public init(position: Position, instrument: DrumInstrument, velocity: UInt8) {
        let supported: ClosedRange<UInt8> = Self.supportedVelocities
        self.position = position
        self.instrument = instrument
        self.velocity = min(max(velocity, supported.lowerBound), supported.upperBound)
    }
}
