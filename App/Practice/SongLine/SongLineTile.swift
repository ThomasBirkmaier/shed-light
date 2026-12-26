import CoreGraphics
import Notation

/// The images of a few bars of the whole song, drawn once so that a frame only has to move them.
nonisolated final class SongLineTile: Sendable {
    /// The width of a bar in points from which each bar gets a thin line.
    private static let linedBarWidth: Double = 7
    /// The room for a hit that reaches beyond the last bar, in points.
    static let spill: Double = 12

    /// The fields of the fills and the lines of the bars.
    let ground: CGImage?
    /// The same for bars that repeat.
    let loopGround: CGImage?
    /// The hits.
    let hits: CGImage?

    /// Draws some bars of a song.
    ///
    /// - Parameters:
    ///   - bars: The indices of the bars.
    ///   - song: The song in miniature.
    ///   - barWidth: The width of a bar in points.
    ///   - height: The height of the images in points.
    ///   - look: How the images look.
    init(bars: Range<Int>, of song: Miniature, barWidth: Double, height: Double, look: Look) {
        let size: CGSize = .init(width: Double(bars.count) * barWidth + Self.spill, height: height)
        func image(of marks: [Mark]) -> CGImage? {
            MarkPainter.image(of: marks, in: CGRect(origin: .zero, size: size), look: look)
        }
        func ground(isInLoop: Bool) -> CGImage? {
            image(
                of: song.ground(
                    ofBars: bars,
                    barWidth: barWidth,
                    height: height,
                    barsPerLine: barWidth > Self.linedBarWidth ? 1 : nil,
                    isInLoop: isInLoop
                )
            )
        }
        self.ground = ground(isInLoop: false)
        loopGround = ground(isInLoop: true)
        hits = image(of: song.hits(ofBars: bars, barWidth: barWidth, height: height))
    }
}
