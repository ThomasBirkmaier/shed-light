/// A song as one long line of music, cut into rows that are drawn one by one.
///
/// The stage always shows a single line of music, so that no fill breaks into two. Which part of the line it shows, the
/// layout does not know: a stage can stand anywhere and moves freely.
public struct StageLayout: Sendable {
    /// The width in points that a row fills with bars.
    private static let rowWidth: Double = 400
    /// How far around a row its hits are known, in sixteenth notes.
    private static let surroundings: Double = 4
    /// How far a row draws beyond its end: a line to the next hit is never longer than this number of sixteenth notes,
    /// and a mark never wider than this number of points.
    private static let longestWay: Double = 2.5
    private static let widestMark: Double = 32

    /// The rows in the order of their time.
    public let rows: [Row]
    /// The width of one sixteenth note in points.
    public let scale: Double

    /// Cuts a song into rows.
    ///
    /// - Parameters:
    ///   - song: The song.
    ///   - visibility: Which hits the stage shows.
    ///   - stage: The place where the rows stand.
    ///   - style: The style in which the rows will be drawn; it decides how wide the names are.
    ///   - scale: The width of one sixteenth note in points.
    public init(
        song: NotedSong,
        visibility: Visibility,
        stage: Stage,
        style: NotationStyle,
        scale: Double
    ) {
        self.scale = scale
        let laneHeight = RowGeometry.laneHeight(for: song.lanes, on: stage)
        let height = min(stage.height, RowGeometry.height(for: song.lanes, laneHeight: laneHeight))
        let shown = song.measures.filter { visibility.showsNotes(of: $0, in: song) }
        rows = Self.groups(of: song.measures, length: Self.rowWidth / scale).map { bars in
            let measures = song.measures[bars]
            let range = song.measures[bars.lowerBound].start..<song.measures[bars.upperBound - 1].end
            let near = song.score.notes(
                in: range.lowerBound - Self.surroundings..<range.upperBound + Self.surroundings
            )
            let width = (range.upperBound - range.lowerBound + Self.longestWay) * scale + Self.widestMark
            return Row(
                range: range,
                width: style.margin + width,
                height: height,
                measures: Array(song.measures[bars.lowerBound...].prefix(bars.count + 1)),
                captionedMeasures: measures.filter { visibility.showsCaption(of: $0, in: song) },
                notes: visibility == .all
                    ? Array(near) : near.filter { note in shown.contains { $0.contains(note.position) } },
                lanes: song.lanes,
                fills: song.fills.filter { Timing.overlap($0, range) },
                scale: scale,
                largestMark: stage.largestMark,
                laneHeight: laneHeight
            )
        }
    }

    /// Groups bars that follow each other, each group with as many of them as a length has room for.
    private static func groups(of measures: [Measure], length: Double) -> [Range<Int>] {
        measures.indices.reduce(into: []) { groups, index in
            if let group = groups.last, measures[index].end - measures[group.lowerBound].start <= length {
                groups[groups.count - 1] = group.lowerBound..<index + 1
            } else {
                groups.append(index..<index + 1)
            }
        }
    }

    /// The rows that show a part of the song.
    ///
    /// - Parameter range: The part in sixteenth notes from the start of the song.
    /// - Returns: The indices of the rows.
    public func rows(in range: Range<Double>) -> Range<Int> {
        let first = rows.partitioningIndex { $0.range.upperBound > range.lowerBound + Timing.tolerance }
        let last = rows.partitioningIndex { $0.range.lowerBound >= range.upperBound - Timing.tolerance }
        return first..<max(first, last)
    }
}
