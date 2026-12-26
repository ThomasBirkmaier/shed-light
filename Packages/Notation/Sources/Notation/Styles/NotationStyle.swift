/// The ways in which the stage can draw the same hits.
///
/// The raw value is the name that a drummer reads. The settings are stored with it, so it stays the same.
public enum NotationStyle: String, CaseIterable, Sendable {
    /// Even hits on one drum form a block that is divided at every beat.
    case blocks = "Blocks"
    /// Every hit is a block in a field for each beat.
    case grid = "Grid"
    /// A line follows the hands from drum to drum.
    case handPath = "Hand path"
    /// Stems and beams join the hits, as in a printed score.
    case score = "Score"

    /// The width at the left of each row that the names of the drums need, in points.
    public var namesWidth: Double {
        switch self {
        case .blocks, .grid, .handPath, .score:
            RowGeometry.nameWidth
        }
    }

    /// The distance of the first beat from the left edge of each row, in points.
    var margin: Double {
        switch self {
        case .blocks:
            BlocksPicture.margin

        case .grid:
            GridPicture.margin

        case .handPath:
            HandPathPicture.margin

        case .score:
            ScorePicture.margin
        }
    }

    /// The height in points that a row can use.
    ///
    /// - Parameter drums: The drums and cymbals that the row has lines for.
    /// - Returns: The height; more would only tear the lines apart.
    func largestHeight(for drums: Set<Drum>) -> Double {
        switch self {
        case .blocks, .grid, .handPath, .score:
            RowGeometry.largestHeight(for: drums)
        }
    }

    /// Draws a row in this style.
    ///
    /// - Parameter row: The row to draw.
    /// - Returns: The picture of the row.
    public func picture(of row: Row) -> any RowPicture {
        switch self {
        case .blocks:
            BlocksPicture(row: row)

        case .grid:
            GridPicture(row: row)

        case .handPath:
            HandPathPicture(row: row)

        case .score:
            ScorePicture(row: row)
        }
    }
}
