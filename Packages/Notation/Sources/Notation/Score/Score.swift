/// The hits of a song, prepared for drawing.
public struct Score: Sendable {
    /// The number of kicks that make an even chain a carpet instead of a figure to read.
    private static let carpetLength: Int = 8
    /// The longest step in sixteenth notes between two kicks of a carpet.
    private static let carpetStep: Double = 1.01
    /// The number of even kicks that a drummer still reads one by one in the blocks.
    static let longestReadChain: Int = 8
    /// The largest difference in sixteenth notes between two steps that count as equal.
    static let evenness: Double = 0.05

    /// The hits in the order of their time.
    let notes: [Note]

    /// Prepares the hits of a song.
    ///
    /// - Parameter strokes: The hits in any order.
    public init(strokes: [Stroke]) {
        let sorted = strokes.sorted { ($0.position, $0.drum.rawValue) < ($1.position, $1.drum.rawValue) }
        let shown = Self.withoutCovered(sorted)
        let chains = shown.filter { $0.drum == .kick }.map(\.position).evenChains(within: Self.evenness)
        let carpet = Self.positions(in: chains, ofAtLeast: Self.carpetLength, upTo: Self.carpetStep)
        let long = Self.positions(
            in: chains, ofAtLeast: Self.longestReadChain + 1, upTo: BlocksFigure.longestBlockStep
        )
        notes = zip(shown, LineMoment.moments(of: shown)).map { stroke, moment in
            Note(
                stroke: stroke,
                isCarpet: stroke.drum == .kick && carpet.contains(stroke.position),
                isInLongChain: stroke.drum == .kick && long.contains(stroke.position),
                moment: moment
            )
        }
    }

    /// Leaves out what another hit covers on a line that keeps time.
    ///
    /// Such a line belongs to one instrument, which a stick hits once at a time. What rings on is what one hears, as
    /// loud as the louder one of both.
    ///
    /// - Parameter strokes: The hits in the order of their time and, at the same time, with what rings on at the end.
    /// - Returns: The hits that a picture shows.
    private static func withoutCovered(_ strokes: [Stroke]) -> [Stroke] {
        var last: [Lane: Int] = [:]
        return strokes.reduce(into: []) { shown, stroke in
            let lane = Lane(stroke.drum)
            if lane.isQuiet, let index = last[lane], shown[index].position.isTogether(with: stroke.position) {
                let covered = shown[index]
                shown[index] = Stroke(
                    position: covered.position,
                    drum: stroke.drum.rawValue < covered.drum.rawValue ? covered.drum : stroke.drum,
                    velocity: max(covered.velocity, stroke.velocity)
                )
            } else {
                last[lane] = shown.count
                shown.append(stroke)
            }
        }
    }

    /// The times of all hits in the chains with at least a number of hits and at most a step.
    private static func positions(
        in chains: [EvenChain], ofAtLeast count: Int, upTo step: Double
    ) -> Set<Double> {
        var positions: Set<Double> = []
        for chain in chains where chain.step <= step && chain.positions.count >= count {
            positions.formUnion(chain.positions)
        }
        return positions
    }

    /// The hits in a stretch of time, in the order of their time.
    func notes(in range: Range<Double>) -> ArraySlice<Note> {
        let ends = [range.lowerBound, range.upperBound].map(Timing.place)
        let places = ends.map { end in notes.partitioningIndex { Timing.place(of: $0.position) >= end } }
        return notes[min(places[0], places[1])..<places[1]]
    }
}
