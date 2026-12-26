/// The rows of music that stand on the stage one after the other.
///
/// The stage always shows a single row, so that no fill breaks into two lines. The row stands still
/// while it is played; the next one takes its place at the start of a bar. Rows can share bars.
public struct StageLayout: Sendable {
    /// The free space at the right of a row in points.
    private static let trailingSpace: Double = 4
    /// How far around a row its hits are known, in sixteenth notes.
    private static let surroundings: Double = 4

    /// The rows in the order of their time.
    public let rows: [Row]
    /// The width at the left of each row that holds the names of the drums, in points.
    private let margin: Double

    /// Splits an excerpt into rows that fit a stage.
    ///
    /// - Parameters:
    ///   - excerpt: The part of the song to show.
    ///   - score: The hits of the song.
    ///   - stage: The place where the rows stand.
    ///   - style: The style in which the rows will be drawn; it decides how wide the names are and how high a row gets.
    public init(excerpt: Excerpt, score: Score, stage: Stage, style: NotationStyle) {
        let measures = excerpt.visibleMeasures
        let room = max(1, stage.width - style.margin - Self.trailingSpace)
        let plan = RowPlan(measures: measures, fills: excerpt.fills, stage: stage, width: room)
        let drums = Set(score.notes.map(\.drum))
        margin = style.margin
        rows = plan.groups.map { group in
            let time = Self.range(of: measures[group.bars], in: excerpt)
            return Row(
                entry: max(measures[group.entry].start, excerpt.range.lowerBound),
                range: time,
                width: stage.width,
                height: min(stage.height, style.largestHeight(for: drums)),
                measures: Array(measures[group.bars]),
                captionedMeasures: measures[group.bars].filter(excerpt.showsCaption),
                notes: Self.visibleNotes(of: score, around: time, in: excerpt),
                drums: drums,
                fills: excerpt.fills(in: time),
                scale: room / max(1, time.upperBound - time.lowerBound)
            )
        }
    }

    /// The time of a group of bars, cut to the time that the excerpt shows.
    private static func range(of group: ArraySlice<Measure>, in excerpt: Excerpt) -> Range<Double> {
        let start = max(group.first?.start ?? 0, excerpt.range.lowerBound)
        let end = min(group.last?.end ?? 0, excerpt.range.upperBound)
        return start..<max(start, end)
    }

    /// The hits in and around a stretch of time that the excerpt does not hide.
    private static func visibleNotes(
        of score: Score,
        around time: Range<Double>,
        in excerpt: Excerpt
    ) -> [Note] {
        let near = score.notes(in: (time.lowerBound - surroundings)..<(time.upperBound + surroundings))
        guard excerpt.visibility != .all else {
            return Array(near)
        }
        let shown = excerpt.measures.filter(excerpt.showsNotes)
        return near.filter { note in
            shown.contains { $0.contains(note.position) }
        }
    }

    /// The row that stands on the stage while a time is played.
    ///
    /// - Parameter position: The time in sixteenth notes from the start of the song.
    /// - Returns: The index of the row, or 0 if the stage has none.
    public func row(at position: Double) -> Int {
        let next = rows.partitioningIndex { $0.entry > position + Timing.tolerance }
        return max(0, next - 1)
    }

    /// The time that a place in a row stands for.
    ///
    /// - Parameters:
    ///   - x: The distance from the left edge of the row in points.
    ///   - index: The index of the row.
    /// - Returns: The time in sixteenth notes from the start of the song, or nothing if the stage has no such row.
    public func position(atX x: Double, inRow index: Int) -> Double? {
        guard rows.indices.contains(index) else {
            return nil
        }
        let row = rows[index]
        let position = row.range.lowerBound + (x - margin) / row.scale
        return max(row.range.lowerBound, min(position, Timing.lastMoment(of: row.range)))
    }
}
