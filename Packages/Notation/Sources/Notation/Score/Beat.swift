/// One counted beat of a bar.
struct Beat: Equatable {
    /// The number that a drummer counts, starting at 1 in every bar.
    let number: Int
    /// The start of the beat, in sixteenth notes from the start of the song.
    let start: Double
    /// The length of the beat in sixteenth notes.
    let length: Double
    /// The bar of the beat.
    let measure: Measure

    /// The end of the beat, in sixteenth notes from the start of the song.
    var end: Double { start + length }

    /// Whether the beat is the first one of its bar.
    var isFirst: Bool { number == 1 }

    /// Whether a time lies in the beat.
    func contains(_ position: Double) -> Bool {
        position >= start && position < end
    }

    /// Whether a hit belongs to the beat, which a drummer often strikes a little early.
    func holds(_ position: Double) -> Bool {
        Timing.isInside(position, of: start..<end)
    }
}
