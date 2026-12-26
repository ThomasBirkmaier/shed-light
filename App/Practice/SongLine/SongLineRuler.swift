import CoreGraphics
import PracticeCore

/// Draws the lines at the start of each section and the marks at every few bars of the line of the song.
struct SongLineRuler {
    /// The measures of the lines in points unless a comment says otherwise.
    private enum Metrics {
        /// How far the line at a section reaches above and below the drawing.
        static let sectionTop: CGFloat = 3
        static let sectionBottom: CGFloat = 9
        /// The number of bars between two marks, and the height of a mark.
        static let countedBars: Int = 4
        static let countHeight: CGFloat = 4
        static let lineWidth: CGFloat = 1
        /// The width of a sixteenth note from which there is room for the marks.
        static let countedScale: Double = 0.15
    }

    /// The upper and the lower edge of the drawing.
    let top: CGFloat
    let base: CGFloat

    /// Returns the lines of a song, which start at its first bar.
    ///
    /// - Parameters:
    ///   - song: The song.
    ///   - scale: The width of a sixteenth note.
    /// - Returns: The lines.
    func path(of song: Song, scale: Double) -> CGPath {
        let path: CGMutablePath = .init()
        let step: Int = scale > Metrics.countedScale ? Metrics.countedBars : .max
        for section: Section in song.sections {
            for index: Int in stride(from: 0, to: section.bars.count, by: step) {
                let isStart: Bool = index == 0
                let bar: PracticeBar = song.practiceBars[section.bars.lowerBound + index]
                let first: CGFloat = isStart ? top - Metrics.sectionTop : base
                let last: CGFloat = base + (isStart ? Metrics.sectionBottom : Metrics.countHeight)
                path.addRect(
                    CGRect(
                        x: bar.range.lowerBound.sixteenths * scale - Metrics.lineWidth.half,
                        y: first,
                        width: Metrics.lineWidth,
                        height: last - first
                    )
                )
            }
        }
        return path
    }
}
