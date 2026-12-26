/// The place on the screen where the notes stand.
public struct Stage: Equatable, Sendable {
    /// The measures that depend on the shape of the screen, in points.
    private struct Metrics {
        // The names of the arguments say what the numbers are.
        // swiftlint:disable no_magic_numbers

        /// The measures on a screen that lies on its side.
        static let wide: Self = .init(
            smallestStep: 3,
            narrowestStep: 10.5,
            widestStep: 17,
            largestMark: 19,
            markGap: 7
        )
        /// The measures on an upright screen.
        static let upright: Self = .init(
            smallestStep: 2.6,
            narrowestStep: 7,
            widestStep: 12,
            largestMark: 32,
            markGap: 20
        )

        // swiftlint:enable no_magic_numbers

        /// The width that a sixteenth note of a section gets at least while the stage shows all of it.
        let smallestStep: Double
        /// The width that a sixteenth note gets at least as long as the drummer does not change it.
        let narrowestStep: Double
        /// The width that a sixteenth note of a short loop gets at most.
        let widestStep: Double
        /// The height that a mark gets at most.
        let largestMark: Double
        /// The space between the marks of two lines.
        let markGap: Double
    }

    /// The width in points from which a stage lies on its side.
    private static let wideWidth: Double = 480

    /// The width in points.
    public let width: Double
    /// The height in points.
    public let height: Double

    /// Whether the screen of the stage lies on its side.
    public var isWide: Bool { width >= Self.wideWidth }
    /// The measures for the shape of the screen.
    private var metrics: Metrics { isWide ? .wide : .upright }
    /// The width in points that a sixteenth note of a section gets at least while the stage shows all of it.
    var smallestStep: Double { metrics.smallestStep }
    /// The width in points that a sixteenth note gets at least as long as the drummer does not change it.
    var narrowestStep: Double { metrics.narrowestStep }
    /// The width in points that a sixteenth note of a short loop gets at most.
    var widestStep: Double { metrics.widestStep }
    /// The height in points that a mark gets at most.
    var largestMark: Double { metrics.largestMark }
    /// The height in points that the line of a drum gets at most.
    var laneHeight: Double { metrics.largestMark + metrics.markGap }

    /// Describes a stage.
    ///
    /// - Parameters:
    ///   - width: The width in points.
    ///   - height: The height in points.
    public init(width: Double, height: Double) {
        self.width = width
        self.height = height
    }
}
