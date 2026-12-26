/// The hits of a song, prepared for drawing.
public struct Score: Sendable {
    /// The number of kicks that make an even chain a carpet instead of a figure to read.
    private static let carpetLength: Int = 8
    /// The longest step in sixteenth notes between two kicks of a carpet.
    private static let carpetStep: Double = 1.01
    /// The largest difference in sixteenth notes between two steps that count as equal.
    private static let evenness: Double = 0.05

    /// The hits in the order of their time.
    let notes: [Note]

    /// Prepares the hits of a song.
    ///
    /// - Parameter strokes: The hits in any order.
    public init(strokes: [Stroke]) {
        let sorted = strokes.sorted { ($0.position, $0.drum.rawValue) < ($1.position, $1.drum.rawValue) }
        let carpet = Self.carpetPositions(in: sorted)
        notes = sorted.map { stroke in
            Note(stroke: stroke, isCarpet: stroke.drum == .kick && carpet.contains(stroke.position))
        }
    }

    /// The times of all kicks that belong to a long and even chain.
    private static func carpetPositions(in strokes: [Stroke]) -> Set<Double> {
        let kicks = strokes.filter { $0.drum == .kick }.map(\.position)
        var carpet: Set<Double> = []
        for chain in kicks.evenChains(within: evenness)
        where chain.step <= carpetStep && chain.positions.count >= carpetLength {
            carpet.formUnion(chain.positions)
        }
        return carpet
    }

    /// The hits in a stretch of time, in the order of their time.
    func notes(in range: Range<Double>) -> ArraySlice<Note> {
        let first = notes.partitioningIndex { $0.position >= range.lowerBound - Timing.tolerance }
        let last = notes.partitioningIndex { $0.position >= range.upperBound - Timing.tolerance }
        return notes[min(first, last)..<last]
    }
}
