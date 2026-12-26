/// The place on the screen where the row of music stands.
public struct Stage: Equatable, Sendable {
    /// The width in points from which a stage lies on its side.
    private static let wideWidth: Double = 560
    /// The width in points that a sixteenth note gets at least on a wide stage.
    private static let wideStep: Double = 14
    /// The width in points that a sixteenth note gets at least on an upright stage.
    private static let uprightStep: Double = 10
    /// The share of the usual width with which a sixteenth note makes do so that a whole loop fits.
    private static let loopShare: Double = 0.72
    /// The share of the usual width with which a sixteenth note makes do so that a fill and the bar before it fit.
    private static let fillShare: Double = 0.85

    /// The width in points.
    public let width: Double
    /// The height in points.
    public let height: Double
    /// The number of bars that a drummer wants in a row, or nothing if the size of the stage decides.
    public let barsPerRow: Int?

    /// The width in points that a sixteenth note gets at least.
    var narrowestStep: Double { width >= Self.wideWidth ? Self.wideStep : Self.uprightStep }
    /// The width in points that a sixteenth note gets at least where a whole loop stands on the stage.
    var narrowestLoopStep: Double { narrowestStep * Self.loopShare }
    /// The width in points that a sixteenth note gets at least where a fill needs the room.
    var narrowestFillStep: Double { narrowestStep * Self.fillShare }

    /// Describes a stage.
    ///
    /// - Parameters:
    ///   - width: The width in points.
    ///   - height: The height in points.
    ///   - barsPerRow: The number of bars that a drummer wants in a row, or nothing if the size of the stage decides.
    public init(width: Double, height: Double, barsPerRow: Int? = nil) {
        self.width = width
        self.height = height
        self.barsPerRow = barsPerRow
    }
}
