/// A song in the terms of a drummer: its bars, its fills and its hits.
public struct NotedSong: Sendable {
    /// The bars in the order of their time.
    public let measures: [Measure]
    /// The times of the fills in the order of their time, in sixteenth notes from the start of the song.
    public let fills: [Range<Double>]
    /// The hits.
    public let score: Score
    /// The lines for the drums and cymbals of the song.
    let lanes: Set<Lane>
    /// The usual length of a bar in sixteenth notes.
    let usualBar: Double

    /// The end of the song, in sixteenth notes from its start.
    public var end: Double { measures.last?.end ?? 0 }

    /// Describes a song.
    ///
    /// - Parameters:
    ///   - measures: The bars in the order of their time.
    ///   - fills: The times of the fills in the order of their time.
    ///   - score: The hits.
    public init(measures: [Measure], fills: [Range<Double>], score: Score) {
        self.measures = measures
        self.fills = fills
        self.score = score
        lanes = Lane.lines(for: score.notes)
        let lengths = measures.map { $0.end - $0.start }.sorted()
        usualBar = lengths.isEmpty ? 1 : max(1, lengths[lengths.count.half])
    }

    /// Whether a fill reaches into a bar.
    func hasFill(in measure: Measure) -> Bool {
        fills.contains { Timing.overlap($0, measure.range) }
    }
}
