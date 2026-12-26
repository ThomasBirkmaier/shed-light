/// The part of a song that the stage shows.
public struct Excerpt: Sendable {
    /// Which hits the stage shows.
    public enum Visibility: Sendable {
        /// Every hit.
        case all
        /// No hits and no captions, only the beats.
        case beats
        /// Only the hits in bars with a fill; the other bars show their captions.
        case fills
        /// No hits, only the captions of the bars.
        case order
    }

    /// The time that the stage shows, in sixteenth notes from the start of the song.
    public let range: Range<Double>
    /// The bars of the song in the order of their time.
    let measures: [Measure]
    /// The times of the fills in the order of their time.
    let fills: [Range<Double>]
    /// Which hits the stage shows.
    let visibility: Visibility

    /// The bars of the song that the stage shows at least in part.
    var visibleMeasures: [Measure] {
        measures.filter { Timing.overlap($0.range, range) }
    }

    /// Describes the part of a song that the stage shows.
    ///
    /// - Parameters:
    ///   - range: The time to show, in sixteenth notes from the start of the song.
    ///   - measures: The bars of the song in the order of their time.
    ///   - fills: The times of the fills to mark, in the order of their time.
    ///   - visibility: Which hits the stage shows.
    public init(range: Range<Double>, measures: [Measure], fills: [Range<Double>], visibility: Visibility) {
        self.range = range
        self.measures = measures
        self.fills = fills
        self.visibility = visibility
    }

    /// The fills that reach into a stretch of time.
    func fills(in stretch: Range<Double>) -> [Range<Double>] {
        fills.filter { Timing.overlap($0, stretch) }
    }

    /// Whether the stage shows the hits of a bar.
    func showsNotes(of measure: Measure) -> Bool {
        switch visibility {
        case .all:
            true

        case .fills:
            !fills(in: measure.range).isEmpty

        case .beats, .order:
            false
        }
    }

    /// Whether the stage shows the caption of a bar in place of its hits.
    func showsCaption(of measure: Measure) -> Bool {
        visibility != .beats && !showsNotes(of: measure)
    }
}
