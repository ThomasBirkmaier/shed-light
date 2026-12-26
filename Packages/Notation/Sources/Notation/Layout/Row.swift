/// One line of music on the stage, as every style of notation receives it.
public struct Row: Sendable {
    /// The time that brings the row to the stage, in sixteenth notes from the start of the song.
    public let entry: Double
    /// The time that the row shows, in sixteenth notes from the start of the song.
    public let range: Range<Double>
    /// The width of the row in points.
    public let width: Double
    /// The height of the row in points.
    public let height: Double
    /// The bars of the row.
    let measures: [Measure]
    /// The bars of the row that show their captions in place of their hits.
    let captionedMeasures: [Measure]
    /// The hits of the row and those shortly before and after it.
    let notes: [Note]
    /// The drums and cymbals of the song, so that each of them keeps its height in every row.
    let drums: Set<Drum>
    /// The times of the fills that reach into the row.
    let fills: [Range<Double>]
    /// The width of one sixteenth note in points.
    let scale: Double

    /// The hits of the row itself.
    var ownNotes: [Note] {
        notes.filter { contains($0.position) }
    }

    /// The beats of the row in the order of their time.
    var beats: [Beat] {
        measures.flatMap(\.beats).filter { contains($0.start) }
    }

    /// Whether a time belongs to the row and not only to its surroundings.
    func contains(_ position: Double) -> Bool {
        Timing.isInside(position, of: range)
    }
}
