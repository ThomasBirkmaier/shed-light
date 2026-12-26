import Notation
import UIKit

/// One row of notes that stands still while a line moves over it.
///
/// The images of the row are drawn once. A frame only moves the edge between the played and the
/// coming hits, so it costs nearly nothing.
final class RowView: UIView {
    /// The ground of the row.
    private let groundLayer: CALayer = .init()
    /// The ground around the beat that plays.
    private let beatLayer: CALayer = .init()
    /// The hits to the left of the playhead.
    private let playedLayer: CALayer = .init()
    /// The hits to the right of the playhead.
    private let comingLayer: CALayer = .init()
    /// The hits that sound.
    private let soundingLayer: MarkLayer = .init()
    /// The line at the time that plays.
    private let playheadLayer: MarkLayer = .init()
    /// The bars that the drummer marks with a finger.
    private let selectionLayer: CALayer = .init()
    /// The images of the row, or nothing before the first one.
    private(set) var canvas: RowCanvas?
    /// The index of the beat that the row shows as played.
    private var beat: Int?

    /// Creates an empty row.
    init() {
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        clipsToBounds = true
        backgroundColor = UIColor(resource: .stage)
        for layer: CALayer in [
            groundLayer, beatLayer, selectionLayer, playedLayer, comingLayer, soundingLayer, playheadLayer
        ] {
            layer.anchorPoint = .zero
            self.layer.addSublayer(layer)
        }
        selectionLayer.backgroundColor =
            UIColor(resource: .ink).withAlphaComponent(Theme.selectionOpacity).cgColor
        selectionLayer.cornerRadius = Theme.smallRadius
        beatLayer.backgroundColor = UIColor(resource: .stage).cgColor
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        nil
    }

    /// Runs changes of layers without the animations that they have by default.
    private static func withoutAnimation(_ change: () -> Void) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        change()
        CATransaction.commit()
    }

    /// Shows another row.
    func show(_ canvas: RowCanvas) {
        self.canvas = canvas
        beat = nil
        // The names stand in a view of their own, which does not move.
        bounds = CGRect(
            x: canvas.namesWidth,
            y: 0,
            width: canvas.bounds.width - canvas.namesWidth,
            height: canvas.bounds.height
        )
        Self.withoutAnimation {
            groundLayer.frame = canvas.bounds
            groundLayer.contents = canvas.ground
            playedLayer.contents = canvas.hits
            comingLayer.contents = canvas.hits
            playedLayer.opacity = Float(canvas.picture.playedOpacity)
            beatLayer.isHidden = true
            selectionLayer.isHidden = true
        }
    }

    /// Stands in the middle of the stage to the right of the names.
    ///
    /// - Parameters:
    ///   - stage: The place of the stage.
    ///   - shift: The distance to the right of the place where the row belongs, in points.
    func place(in stage: CGRect, shift: CGFloat) {
        center = CGPoint(x: bounds.midX + shift, y: stage.midY)
    }

    /// Shows a time.
    ///
    /// - Parameters:
    ///   - position: The time in sixteenth notes from the start of the song.
    ///   - isPlaying: Whether the song plays, so that the played hits step back.
    func show(_ position: Double, isPlaying: Bool) {
        guard let canvas: RowCanvas else {
            return
        }
        Self.withoutAnimation {
            let edge: CGFloat = min(max(canvas.picture.x(of: position), 0), canvas.bounds.width)
            split(at: isPlaying ? edge : 0, width: canvas.bounds.width)
            showBeat(isPlaying ? canvas.picture.beat(at: position) : nil)
            soundingLayer.show(isPlaying ? canvas.picture.soundingHits(at: position) : [])
            playheadLayer.show(canvas.picture.playhead(at: position))
        }
    }

    /// Marks a stretch of time, or nothing.
    ///
    /// - Parameter range: The stretch in sixteenth notes from the start of the song.
    func select(_ range: Range<Double>?) {
        guard let canvas: RowCanvas, let range: Range<Double> else {
            selectionLayer.isHidden = true
            return
        }
        let start: Double = max(range.lowerBound, canvas.row.range.lowerBound)
        let end: Double = min(range.upperBound, canvas.row.range.upperBound)
        Self.withoutAnimation {
            selectionLayer.isHidden = start >= end
            selectionLayer.frame = CGRect(
                x: canvas.picture.x(of: start),
                y: 0,
                width: canvas.picture.x(of: max(start, end)) - canvas.picture.x(of: start),
                height: canvas.bounds.height
            )
        }
    }

    /// Parts the hits at a distance from the left edge.
    private func split(at edge: CGFloat, width: CGFloat) {
        let share: CGFloat = width > 0 ? edge / width : 0
        let height: CGFloat = bounds.height
        playedLayer.frame = CGRect(x: 0, y: 0, width: edge, height: height)
        playedLayer.contentsRect = CGRect(x: 0, y: 0, width: share, height: 1)
        comingLayer.frame = CGRect(x: edge, y: 0, width: width - edge, height: height)
        comingLayer.contentsRect = CGRect(x: share, y: 0, width: 1 - share, height: 1)
    }

    /// Lights the beat that plays.
    private func showBeat(_ beat: Int?) {
        guard beat != self.beat else {
            return
        }
        self.beat = beat
        guard let beat: Int, let canvas: RowCanvas, let box: Box = canvas.picture.frame(ofBeat: beat) else {
            beatLayer.isHidden = true
            return
        }
        beatLayer.isHidden = false
        beatLayer.frame = CGRect(box)
        beatLayer.contents = canvas.ground(during: beat, in: CGRect(box))
    }
}
