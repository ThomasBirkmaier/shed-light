/// A bar as a drummer counts it.
///
/// A row of single quarter notes, which a MIDI file can use to accent every click before a new section, counts as
/// ordinary bars.
public struct PracticeBar: Hashable, Sendable {
    /// The number of the bar at the same place in the MIDI file, counted from 1.
    public let number: Int

    /// The stretch of the song that the bar covers.
    ///
    /// A change of the time signature can cut it short.
    public let range: PositionRange

    /// The time signature of the bar.
    public let timeSignature: TimeSignature

    /// Tells whether the bar stands for single quarter notes of the MIDI file.
    public let joinsQuarterBars: Bool
}
