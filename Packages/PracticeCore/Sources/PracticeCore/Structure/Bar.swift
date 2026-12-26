/// A bar with a time signature of the MIDI file.
public struct Bar: Hashable, Sendable {
    /// The number of the bar in the song, counted from 1.
    public let number: Int

    /// The stretch of the song that the bar covers.
    ///
    /// A change of the time signature can cut it short.
    public let range: PositionRange

    /// The time signature of the bar.
    public let timeSignature: TimeSignature
}
