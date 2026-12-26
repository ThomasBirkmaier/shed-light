import Foundation

/// The files of a song: the notes, and the recordings that a music program can write of it.
struct PartFiles {
    /// The MIDI file.
    let score: URL
    /// The recording of only the drums, a click for each stroke.
    let drums: URL
    /// The recording without the drums.
    let band: URL
    /// The recording of everything.
    let mix: URL
}
