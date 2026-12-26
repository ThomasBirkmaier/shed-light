/// A note of a MIDI file before it is clear whether it belongs to the drums.
struct MIDIStroke {
    /// The place of the note.
    let position: Position

    /// The channel of the track that holds the note.
    let part: MIDIPart

    /// The number of the key.
    let key: UInt8

    /// The strength from 1 to 127.
    let velocity: UInt8
}
