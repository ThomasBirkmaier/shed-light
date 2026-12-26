/// The places and sizes of the lines in a row, in points.
struct RowGeometry {
    /// The width that the names of the drums need at the left of a row.
    static let nameWidth: Double = 58
    /// The height at the top of a row that holds the numbers of the beats.
    static let headHeight: Double = 22
    /// The height of a line in points that a row with enough room has for a drum.
    private static let largestLine: Double = 44
    /// The share of a line that its mark covers.
    private static let markShare: Double = 0.84
    /// The share of a quiet line that its mark covers.
    private static let quietMarkShare: Double = 0.44
    /// The height in points that a mark gets at most.
    private static let largestMark: Double = 36
    /// The height in points that a mark on a quiet line gets at most, so that the marks stay calm.
    private static let largestQuietMark: Double = 10

    /// The share of a sixteenth note that separates two marks.
    private static let gapShare: Double = 0.16
    /// The limits of the space that separates two marks.
    private static let gapLimits: ClosedRange<Double> = 2...5

    /// The row that is drawn.
    let row: Row
    /// The width at the left of the row that holds the names of the drums.
    let margin: Double
    /// The lines of the row.
    let lanes: Set<Lane>
    /// The space that separates two marks.
    let gap: Double
    /// The middle of each line, from the top of the row.
    private let centers: [Lane: Double]
    /// The height of each line.
    private let heights: [Lane: Double]

    /// Finds the place of every line.
    ///
    /// The lines share the height of the row by their weights. The kick and the snare stand on its bottom.
    ///
    /// - Parameters:
    ///   - row: The row to draw.
    ///   - margin: The width at the left of the row that holds the names of the drums.
    init(row: Row, margin: Double) {
        self.row = row
        self.margin = margin
        gap = (row.scale * Self.gapShare).clamped(to: Self.gapLimits)
        let used = Set(row.drums.map(Lane.init))
        lanes = used

        let total = used.reduce(0) { $0 + $1.weight }
        let unit = min(Self.largestLine, max(0, row.height - Self.headHeight) / max(total, 1))
        let sizes = Dictionary(uniqueKeysWithValues: used.map { ($0, $0.weight * unit) })
        heights = sizes

        var places: [Lane: Double] = [:]
        var bottom = row.height
        for lane in Lane.standing {
            let size = sizes[lane] ?? 0
            places[lane] = bottom - size.half
            bottom -= size
        }
        var top = Self.headHeight
        for lane in Lane.hanging {
            let size = sizes[lane] ?? 0
            places[lane] = top + size.half
            top += size
        }
        centers = places
    }

    /// The height in points that a row can use; more would only tear its lines apart.
    static func largestHeight(for drums: Set<Drum>) -> Double {
        headHeight + Set(drums.map(Lane.init)).reduce(0) { $0 + $1.weight } * largestLine
    }

    /// The distance of a time from the left edge of the row.
    func x(of position: Double) -> Double {
        margin + (position - row.range.lowerBound) * row.scale
    }

    /// The left edge of the mark for a hit.
    func markX(of position: Double) -> Double {
        x(of: position) + gap.half
    }

    /// The middle of a line, from the top of the row.
    func center(of lane: Lane) -> Double {
        centers[lane] ?? 0
    }

    /// The height of a line.
    func height(of lane: Lane) -> Double {
        heights[lane] ?? 0
    }

    /// The height of a loud mark on a line.
    func markHeight(of lane: Lane) -> Double {
        lane.isQuiet
            ? min(Self.largestQuietMark, height(of: lane) * Self.quietMarkShare)
            : min(Self.largestMark, height(of: lane) * Self.markShare)
    }
}
