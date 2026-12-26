/// A time signature that holds from its position to the next change; its first bar starts there.
public struct MeterChange: Hashable, Sendable {
    /// The place where the first bar with the time signature starts.
    public let position: Position

    /// The time signature of the bars from there on.
    public let timeSignature: TimeSignature

    /// Creates a change of the time signature.
    public init(position: Position, timeSignature: TimeSignature) {
        self.position = position
        self.timeSignature = timeSignature
    }
}
