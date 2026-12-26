/// The reason why a MIDI file cannot become a song.
public enum MIDIImportError: Error, Hashable, Sendable {
    /// The file breaks the rules of the format at the given byte.
    case damaged(byte: Int)

    /// The file holds no strokes.
    case noNotes

    /// The file does not start like a MIDI file.
    case notMIDI

    /// The song has more quarter notes than the maximum of a position.
    case tooLong

    /// The file ends before everything that it announces.
    case truncated

    /// The file holds independent patterns instead of one song.
    case unsupportedFormat(Int)

    /// The file counts in frames of a video instead of in parts of a quarter note.
    case unsupportedTimeBase

    /// The file asks for a tempo that the song cannot use, at the given place.
    case unusableTempo(Position)

    /// The file asks for a time signature that the song cannot use, at the given place.
    case unusableTimeSignature(Position)
}
