/// A hit with the time until the next one on the same line.
struct SpacedNote {
    /// The hit.
    let note: Note
    /// The time until the next hit in sixteenth notes; after the last hit it never ends.
    let step: Double
}
