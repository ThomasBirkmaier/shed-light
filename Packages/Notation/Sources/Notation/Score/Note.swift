/// A hit with what its surroundings say about it.
struct Note: Equatable {
    /// The hit itself.
    let stroke: Stroke
    /// Whether the hit is part of a long and even chain of kicks, which a drummer does not read hit by hit.
    let isCarpet: Bool
    /// Whether the hit is part of a chain of kicks that the blocks show in the calm color.
    ///
    /// A row knows only a part of a chain that goes on in the next row, so the song decides.
    let isInLongChain: Bool
    /// What is hit at the same moment on the same line, and how far away the line is hit before and after it.
    let moment: LineMoment

    /// The time of the hit, in sixteenth notes from the start of the song.
    var position: Double { stroke.position }

    /// The drum that is hit.
    var drum: Drum { stroke.drum }

    /// How loud the hit is, in the steps that a picture shows.
    var loudness: Loudness { Loudness(velocity: stroke.velocity) }

    /// Whether the hit still sounds at a time.
    ///
    /// - Parameters:
    ///   - length: How long the hit sounds, in sixteenth notes.
    ///   - time: The time in sixteenth notes from the start of the song.
    /// - Returns: Whether the time lies within the length of the hit.
    func sounds(for length: Double, at time: Double) -> Bool {
        time >= position && time < position + length
    }
}
