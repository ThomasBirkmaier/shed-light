/// The number of beats in a bar and the note value of a beat.
public struct TimeSignature: Hashable, Sendable {
    /// The time signature that holds until a song names its first one: 4/4.
    public static let standard: Self = .init(quarters: standardBeats)

    private static let standardBeats: Int = 4

    private static let largestNoteValueExponent: Int = 6

    /// The numbers of beats that a bar can have.
    public static let supportedBeats: ClosedRange<Int> = 1...99

    /// The note values that a beat can have: the powers of two from a whole note to a sixty-fourth note.
    public static let supportedNoteValues: [Int] = (0...largestNoteValueExponent).map { exponent in
        1 << exponent
    }

    private static let quarterNoteValue: Int = 4

    /// The number of beats in a bar.
    public let beats: Int

    /// The note value of a beat, such as 4 for a quarter note.
    public let noteValue: Int

    /// The length of a beat in ticks.
    public var ticksPerBeat: Int { Position.ticksPerQuarter * Self.quarterNoteValue / noteValue }

    /// The length of a whole bar in ticks.
    public var ticksPerBar: Int { beats * ticksPerBeat }

    /// Tells whether a bar is a single quarter note.
    var isSingleQuarter: Bool { beats == 1 && noteValue == Self.quarterNoteValue }

    /// Creates a time signature, or nothing if a song cannot use it.
    public init?(beats: Int, noteValue: Int) {
        guard Self.supportedBeats.contains(beats), Self.supportedNoteValues.contains(noteValue) else {
            return nil
        }
        self.beats = beats
        self.noteValue = noteValue
    }

    /// Creates a time signature of quarter notes; a number of beats that is not supported becomes the nearest one.
    init(quarters: Int) {
        beats = quarters.clamped(to: Self.supportedBeats)
        noteValue = Self.quarterNoteValue
    }
}
