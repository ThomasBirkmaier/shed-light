import CoreGraphics

/// Decides which part of the recording and of the notes the picture shows: the moment stands in its middle.
struct MatchCamera: Equatable {
    /// The measures of the picture in points.
    enum Metrics {
        /// The space above everything, in which the tip of the stick stands.
        static let top: Double = 14
        /// The space between the recording and the edges of its half.
        static let soundMargin: Double = 4
        /// The space above and below the notes in their half.
        static let notesTop: Double = 6
        static let notesBottom: Double = 2
    }

    /// The smallest and the largest width of a second in points.
    static let scales: ClosedRange<Double> = 16...1_600
    /// The width of a second in points with which the picture opens.
    static let openingScale: Double = 150

    /// The size of the picture in points.
    var size: CGSize = .zero
    /// The width of a second in points.
    var scale: Double = Self.openingScale
    /// How the notes lie against the recording, and the moment in the middle.
    var scene: MatchScene = .start

    /// The place of the moment from the left.
    var center: Double { size.width.half }
    /// The line between the recording and the notes from the top.
    var middle: Double { size.height.half }

    /// The part of the song that the picture shows, in seconds from its start.
    var visible: Range<Double> {
        let reach: Double = max(center, 1) / scale
        return scene.place - reach..<scene.place + reach
    }

    /// The part of the recording that the picture shows, in seconds from its start.
    var visibleSound: Range<Double> {
        visible.lowerBound + scene.offset..<visible.upperBound + scene.offset
    }

    /// Returns the place of a moment of the song from the left.
    func x(of second: Double) -> Double { center + (second - scene.place) * scale }

    /// Returns the place of a moment of the recording from the left.
    func x(ofSound second: Double) -> Double { x(of: second - scene.offset) }
}
