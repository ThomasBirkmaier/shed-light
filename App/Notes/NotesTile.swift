import Notation
import UIKit

/// The layers that show a few bars of the notes.
///
/// Their images are drawn once. A frame only moves them and the edge between the played and the coming hits, so it
/// costs nearly nothing. While the notes change their size, the tile stretches its images.
final class NotesTile {
    /// How far to the left of a bar its line starts, in points.
    private static let lineOverlap: CGFloat = 1

    /// Everything that lies under the hits, so that a tile beside this one can never cover a hit.
    let ground: CALayer = .init()
    /// The hits.
    let hits: CALayer = .init()
    /// The images.
    let canvas: RowCanvas

    /// The ground around the beat that plays.
    private let beatLayer: CALayer = .init()
    /// The hits to the left of the stick.
    private let playedLayer: CALayer = .init()
    /// The hits to the right of the stick.
    private let comingLayer: CALayer = .init()
    /// The hits that sound.
    private let soundingLayer: MarkLayer = .init()
    /// The index of the beat that the tile shows as played.
    private var beat: Int?
    /// The place of the edge between the played and the coming hits, or nothing before the first frame.
    private var edge: CGFloat?

    /// Prepares the layers for some bars.
    init(_ canvas: RowCanvas) {
        self.canvas = canvas
        let bounds: CGRect = canvas.bounds
        let start: CGFloat = canvas.picture.x(of: canvas.row.range.lowerBound) - Self.lineOverlap
        let end: CGFloat = canvas.picture.x(of: canvas.row.range.upperBound) - Self.lineOverlap
        let groundLayer: CALayer = .init()
        let layers: [CALayer] = [
            ground, hits, groundLayer, beatLayer, playedLayer, comingLayer, soundingLayer
        ]
        for layer: CALayer in layers {
            layer.anchorPoint = .zero
        }
        // The first frame gives the tile its place.
        ground.isHidden = true
        hits.isHidden = true
        // The next tile draws what lies beyond the last bar.
        ground.masksToBounds = true
        ground.bounds = CGRect(x: start, y: 0, width: end - start, height: bounds.height)
        hits.bounds = bounds
        groundLayer.frame = bounds
        groundLayer.contents = canvas.ground
        beatLayer.isHidden = true
        beatLayer.backgroundColor = canvas.look.shade(of: UIColor(resource: .stage))
        playedLayer.contents = canvas.hits
        playedLayer.opacity = Float(canvas.picture.playedOpacity)
        comingLayer.contents = canvas.hits
        for layer: CALayer in [groundLayer, beatLayer] {
            ground.addSublayer(layer)
        }
        for layer: CALayer in [playedLayer, comingLayer, soundingLayer] {
            hits.addSublayer(layer)
        }
    }

    /// Moves the bars.
    ///
    /// The caller switches the animations off.
    ///
    /// - Parameters:
    ///   - x: The place of the first bar on the stage.
    ///   - y: The upper edge of the notes on the stage.
    ///   - stretch: How many times wider the images are than they were drawn.
    func place(atX x: CGFloat, y: CGFloat, stretch: CGFloat) {
        let transform: CGAffineTransform = .init(scaleX: stretch, y: 1)
        ground.isHidden = false
        hits.isHidden = false
        ground.setAffineTransform(transform)
        hits.setAffineTransform(transform)
        ground.position = CGPoint(x: x - Self.lineOverlap * stretch, y: y)
        hits.position = CGPoint(x: x - canvas.picture.x(of: canvas.row.range.lowerBound) * stretch, y: y)
    }

    /// Shows a time.
    ///
    /// The caller switches the animations off.
    ///
    /// - Parameters:
    ///   - position: The time in sixteenth notes from the start of the song, or nothing if it is out of view, so that
    ///     no hit steps back.
    ///   - isSounding: Whether the song sounds, so that its hits light up.
    func show(_ position: Double?, isSounding: Bool) {
        let place: CGFloat = position.map(canvas.picture.x) ?? 0
        split(at: min(max(place, 0), canvas.bounds.width))
        let sounding: Double? = isSounding ? position : nil
        showBeat(sounding.flatMap(canvas.picture.beat))
        soundingLayer.show(sounding.map(canvas.picture.soundingHits) ?? [], in: canvas.look.appearance)
    }

    /// Takes the bars off the stage.
    func remove() {
        ground.removeFromSuperlayer()
        hits.removeFromSuperlayer()
    }

    /// Parts the hits at a distance from the left edge.
    private func split(at edge: CGFloat) {
        guard edge != self.edge else {
            return
        }
        self.edge = edge
        let size: CGSize = canvas.bounds.size
        let share: CGFloat = size.width > 0 ? edge / size.width : 0
        playedLayer.frame = CGRect(x: 0, y: 0, width: edge, height: size.height)
        playedLayer.contentsRect = CGRect(x: 0, y: 0, width: share, height: 1)
        comingLayer.frame = CGRect(x: edge, y: 0, width: size.width - edge, height: size.height)
        comingLayer.contentsRect = CGRect(x: share, y: 0, width: 1 - share, height: 1)
    }

    /// Lights the beat that plays.
    private func showBeat(_ beat: Int?) {
        guard beat != self.beat else {
            return
        }
        self.beat = beat
        guard let beat: Int, let box: Box = canvas.picture.frame(ofBeat: beat) else {
            beatLayer.isHidden = true
            return
        }
        beatLayer.isHidden = false
        beatLayer.frame = CGRect(box)
        beatLayer.contents = canvas.ground(during: beat, in: CGRect(box))
    }
}
