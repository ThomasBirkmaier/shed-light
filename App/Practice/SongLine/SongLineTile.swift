import CoreGraphics
import Notation

/// The images of a few bars of the whole song, drawn once so that a frame only has to move them.
nonisolated final class SongLineTile: Sendable {
    /// The bars of a tile.
    struct Part {
        /// The indices of the bars.
        let bars: Range<Int>
        /// The time of the bars in sixteenth notes from the start of the song.
        let range: Range<Double>
    }

    /// The width of a sixteenth note in points from which each bar gets a thin line.
    private static let linedScale: Double = 0.5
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
    ///   - part: The bars.
    ///   - song: The song in miniature.
    ///   - scale: The width of a sixteenth note in points.
    ///   - height: The height of the images in points.
    ///   - look: How the images look.
    init(
        _ part: Part,
        of song: Miniature,
        scale: Double,
        height: Double,
        look: Look
    ) {
        let size: CGSize = .init(width: part.range.length * scale + Self.spill, height: height)
        func image(of marks: [Mark]) -> CGImage? {
            MarkPainter.image(of: marks, in: CGRect(origin: .zero, size: size), look: look)
        }
        func ground(isInLoop: Bool) -> CGImage? {
            image(
                of: song.ground(
                    ofBars: part.bars,
                    step: scale,
                    height: height,
                    hasLines: scale > Self.linedScale,
                    isInLoop: isInLoop
                )
            )
        }
        self.ground = ground(isInLoop: false)
        loopGround = ground(isInLoop: true)
        hits = image(of: song.hits(ofBars: part.bars, step: scale, height: height))
    }
}
