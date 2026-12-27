/// The places and sizes of the lines in a row, in points.
struct RowGeometry {
    /// The width that the names of the drums need at the left of a row.
    static let nameWidth: Double = 52
    /// The height at the top of a row for the line above the notes, the section and the numbers of the beats.
    static let headHeight: Double = 54
    /// The smallest space between the marks of two lines.
    private static let markGap: Double = 8
    /// The share of a low line that its mark covers.
    private static let lowMarkShare: Double = 0.6
    /// The height of a mark on a quiet line as a share of the largest mark, so that the marks stay calm.
    private static let quietMarkShare: Double = 0.36
    /// The height that a mark on a quiet line gets at least if its line has room for it.
    private static let smallestQuietMark: Double = 7

    /// The share of a sixteenth note that separates two marks.
    private static let gapShare: Double = 0.16
    /// The space that separates two marks at most, and the one that they have if there is room for it.
    private static let largestGap: Double = 5
    private static let usualGap: Double = 2
    /// The part of a sixteenth note that the usual space covers at most.
    private static let usualGapShare: Double = 0.3
    /// The width of a sixteenth note below which the round marks get smaller, and their smallest size as a share.
    private static let roomyStep: Double = 5
    private static let smallestShare: Double = 0.4

    /// The row that is drawn.
    let row: Row
    /// The width at the left of the row that holds the names of the drums.
    let margin: Double
    /// The space that separates two marks.
    let gap: Double
    /// The size of the dots and of the cymbals as a share of the usual one, so that many bars do not run together.
    let roundShare: Double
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
        let leastGap = min(Self.usualGap, row.scale * Self.usualGapShare)
        gap = (row.scale * Self.gapShare).clamped(to: leastGap...Self.largestGap)
        roundShare = (row.scale / Self.roomyStep).clamped(to: Self.smallestShare...1)
        let sizes = Dictionary(uniqueKeysWithValues: row.lanes.map { ($0, $0.weight * row.laneHeight) })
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

    /// The height in points that the line of a drum gets on a stage.
    static func laneHeight(for lanes: Set<Lane>, on stage: Stage) -> Double {
        let room = max(0, stage.height - headHeight)
        return min(stage.largestLaneHeight, room / weight(of: lanes))
    }

    /// The height in points of a row whose lines have a height.
    static func height(for lanes: Set<Lane>, laneHeight: Double) -> Double {
        headHeight + weight(of: lanes) * laneHeight
    }

    /// How much of the height of a row some lines get together.
    private static func weight(of lanes: Set<Lane>) -> Double {
        lanes.reduce(0) { $0 + $1.weight }
    }

    /// How much of a fine detail shows while a sixteenth note has its present width, from 0 to 1.
    ///
    /// - Parameters:
    ///   - faint: The width up to which it does not show.
    ///   - full: The width from which it shows in full.
    /// - Returns: The share.
    func share(from faint: Double, to full: Double) -> Double {
        ((row.scale - faint) / (full - faint)).clamped(to: 0...1)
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
        let line = height(of: lane)
        let share = line * Self.lowMarkShare
        return lane.isQuiet
            ? min(max(Self.smallestQuietMark, row.largestMark * Self.quietMarkShare) * roundShare, share)
            : min(row.largestMark, max(share, line - Self.markGap))
    }
}
