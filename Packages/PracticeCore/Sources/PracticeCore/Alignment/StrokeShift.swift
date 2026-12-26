/// A shift of the strokes against the recording by hand; a negative one brings them earlier.
public enum StrokeShift: Hashable, Sendable {
    /// By this number of bars at the start of the MIDI file.
    case bars(Int)

    /// By this number of beats at the start of the MIDI file.
    case beats(Int)

    /// By this number of milliseconds.
    case milliseconds(Int)
}
