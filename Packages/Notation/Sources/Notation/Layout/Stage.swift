/// The place on the screen where the notes stand.
public struct Stage: Equatable, Sendable {
    /// The measures that depend on the shape of the screen, in points.
    private struct Metrics {
        // The names of the arguments say what the numbers are.
        // swiftlint:disable no_magic_numbers

        /// The measures on a screen that lies on its side.
        static let wide: Self = .init(
            narrowestStep: 10.5,
            widestStep: 17,
            largestMark: 19,
            largestLane: 26
        )
        /// The measures on an upright screen.
        static let upright: Self = .init(
            narrowestStep: 7,
            widestStep: 12,
            largestMark: 32,
            largestLane: .infinity
        )

        // swiftlint:enable no_magic_numbers

        /// The width that a sixteenth note gets at least as long as the drummer does not change it.
        let narrowestStep: Double
        /// The width that a sixteenth note of a short loop gets at most.
        let widestStep: Double
        /// The height that a mark gets at most.
        let largestMark: Double
        /// The height that the line of a drum gets at most.
        ///
        /// On an upright screen the lines share the whole height, so that the notes always start and end at the same
        /// places. On its side a screen shows more bars, and higher lines would only tear them apart.
        let largestLane: Double
    }

    /// The width in points from which a stage lies on its side.
    private static let wideWidth: Double = 480

    /// The width in points.
    public let width: Double
    /// The height in points.
    public let height: Double

    /// Whether the screen of the stage lies on its side.
    public let isWide: Bool
    /// The measures for the shape of the screen.
    private var metrics: Metrics { isWide ? .wide : .upright }
    /// The width in points that a sixteenth note gets at least as long as the drummer does not change it.
    var narrowestStep: Double { metrics.narrowestStep }
    /// The width in points that a sixteenth note of a short loop gets at most.
    var widestStep: Double { metrics.widestStep }
    /// The height in points that a mark gets at most.
    var largestMark: Double { metrics.largestMark }
    /// The height in points that the line of a drum gets at most.
    var largestLaneHeight: Double { metrics.largestLane }

    /// Describes a stage whose width tells how the screen lies.
    ///
    /// - Parameters:
    ///   - width: The width in points.
    ///   - height: The height in points.
    public init(width: Double, height: Double) {
        self.init(width: width, height: height, isWide: width >= Self.wideWidth)
    }

    /// Describes a stage beside controls, which can make it narrow although the screen lies on its side.
    ///
    /// - Parameters:
    ///   - width: The width in points.
    ///   - height: The height in points.
    ///   - isWide: Whether the screen of the stage lies on its side.
    public init(width: Double, height: Double, isWide: Bool) {
        self.width = width
        self.height = height
        self.isWide = isWide
    }
}
