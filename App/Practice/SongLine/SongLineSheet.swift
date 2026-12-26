import Notation
import QuartzCore

/// The whole song in miniature in one size, cut into tiles that are drawn when they come into view.
///
/// Until the song has a new size for good, the sheet stretches its images. All of its layers start at the first bar.
final class SongLineSheet {
    /// The layers of a tile.
    private struct TileLayers {
        /// The ground of the bars.
        let ground: CALayer = .init()
        /// The hits, for the pale picture of the whole song.
        let paleHits: CALayer = .init()
        /// The hits again, for the bars that the notes above show.
        let shownHits: CALayer = .init()
        /// The ground and the hits for the bars that repeat.
        let loopGround: CALayer = .init()
        let loopHits: CALayer = .init()

        /// All layers.
        var all: [CALayer] { [ground, paleHits, shownHits, loopGround, loopHits] }
    }

    /// The width of a tile in points.
    private static let tileWidth: Double = 480

    /// The ground of all bars.
    let groundLayer: CALayer = .init()
    /// The hits of the pale picture of the whole song.
    let paleLayer: CALayer = .init()
    /// The hits of the bars that the notes above show.
    let shownLayer: CALayer = .init()
    /// The bars that repeat.
    let loopLayer: CALayer = .init()
    /// The width of a sixteenth note in points for which the images are drawn.
    let scale: Double

    /// The song in miniature.
    private let song: Miniature
    /// The bars of the song in sixteenth notes from its start.
    private let bars: [Range<Double>]
    /// The height of the images in points.
    private let height: Double
    /// How the images look.
    private let look: Look
    /// The number of bars in a tile.
    private let tileLength: Int
    /// The grounds and the hits of the bars that repeat.
    private let loopGrounds: CALayer = .init()
    private let loopHits: CALayer = .init()
    /// The tiles that are drawn, by their index.
    private var tiles: [Int: TileLayers] = [:]
    /// The tiles that are drawn or still in work, by their index.
    private var ordered: Set<Int> = []
    /// The tiles that the line shows.
    private var shown: Range<Int> = 0..<0

    /// Tells whether everything that the line shows is drawn.
    var isReady: Bool { shown.allSatisfy { index in tiles[index] != nil } }

    /// Prepares a sheet without a tile.
    ///
    /// - Parameters:
    ///   - picture: The song.
    ///   - scale: The width of a sixteenth note in points.
    ///   - height: The height of the picture in points.
    ///   - look: How the images look.
    init(of picture: SongPicture, scale: Double, height: Double, look: Look) {
        song = picture.miniature
        bars = picture.song.measures.map(\.range)
        self.scale = scale
        self.height = height
        self.look = look
        let width: Double = picture.song.end * scale
        tileLength = max(1, Int(Self.tileWidth / max(width, 1) * Double(bars.count)))
        loopLayer.addSublayer(loopGrounds)
        loopLayer.addSublayer(loopHits)
    }

    /// Draws some bars away from the main thread.
    @concurrent
    nonisolated private static func draw(
        _ part: SongLineTile.Part,
        of song: Miniature,
        scale: Double,
        height: Double,
        look: Look
    ) async -> SongLineTile {
        SongLineTile(part, of: song, scale: scale, height: height, look: look)
    }

    /// Shows a part of the song.
    ///
    /// - Parameters:
    ///   - part: The part that the line shows.
    ///   - scale: The width of a sixteenth note in points; if it differs from that of the images, they are stretched.
    func show(_ part: Range<Double>, scale: Double) {
        shown = tile(at: part.lowerBound)..<tile(at: part.upperBound) + 1
        for index: Int in shown where ordered.insert(index).inserted {
            order(index)
        }
        let stretch: Double = scale / self.scale
        for (index, tile): (Int, TileLayers) in tiles {
            let range: Range<Double> = content(of: index).range
            let frame: CGRect = .init(
                x: range.lowerBound * scale,
                y: 0,
                width: range.length * scale + SongLineTile.spill * stretch,
                height: height
            )
            for layer: CALayer in tile.all {
                layer.frame = frame
            }
        }
    }

    /// Takes the sheet off the line.
    func remove() {
        for layer: CALayer in [groundLayer, paleLayer, shownLayer, loopLayer] {
            layer.removeFromSuperlayer()
        }
    }

    /// Returns the bars of a tile.
    private func content(of index: Int) -> SongLineTile.Part {
        let indices: Range<Int> = index * tileLength..<min((index + 1) * tileLength, bars.count)
        let start: Double = bars[indices].first?.lowerBound ?? 0
        let end: Double = bars[indices].last?.upperBound ?? start
        return SongLineTile.Part(bars: indices, range: start..<end)
    }

    /// Returns the index of the tile that shows a time, or of the nearest one.
    private func tile(at time: Double) -> Int {
        (bars.lastIndex { bar in bar.lowerBound <= time } ?? 0) / tileLength
    }

    /// Draws a tile, which appears as soon as it is ready.
    private func order(_ index: Int) {
        let part: SongLineTile.Part = content(of: index)
        Task { [weak self, song, scale, height, look] in
            let images: SongLineTile = await Self.draw(
                part,
                of: song,
                scale: scale,
                height: height,
                look: look
            )
            self?.add(images, at: index)
        }
    }

    /// Puts a tile on the sheet; the next frame gives it its place.
    private func add(_ images: SongLineTile, at index: Int) {
        let tile: TileLayers = .init()
        tile.ground.contents = images.ground
        tile.loopGround.contents = images.loopGround
        for layer: CALayer in [tile.paleHits, tile.shownHits, tile.loopHits] {
            layer.contents = images.hits
        }
        tiles[index] = tile
        CATransaction.withoutAnimation {
            groundLayer.addSublayer(tile.ground)
            paleLayer.addSublayer(tile.paleHits)
            shownLayer.addSublayer(tile.shownHits)
            loopGrounds.addSublayer(tile.loopGround)
            loopHits.addSublayer(tile.loopHits)
        }
    }
}
