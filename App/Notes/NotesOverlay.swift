import Notation
import QuartzCore

/// What lies over the notes: the line for the loop, the veils over the bars beside it, and the stick at the time that
/// plays.
final class NotesOverlay {
    /// The layer of everything.
    let layer: CALayer = .init()

    /// The veils and the lines.
    private let frameLayer: MarkLayer = .init()
    /// The stick.
    private let stickLayer: MarkLayer = .init()

    /// Creates an empty overlay.
    init() {
        for part: CALayer in [frameLayer, stickLayer] {
            part.anchorPoint = .zero
            layer.addSublayer(part)
        }
    }

    /// Shows the loop and the time that plays.
    ///
    /// The caller switches the animations off.
    ///
    /// - Parameters:
    ///   - scene: What plays.
    ///   - camera: The view of the song.
    ///   - frame: The place of the notes.
    ///   - top: The upper edge of the notes on the stage.
    ///   - appearance: The look of the screen.
    func show(
        _ scene: NotesCamera.Scene,
        through camera: NotesCamera,
        frame: StageFrame,
        top: Double,
        appearance: Appearance
    ) {
        layer.position.y = top
        var marks: [Mark] = frame.strip(from: camera.view.margin)
        if let loop: Range<Double> = scene.loop {
            let line: Range<Double> = camera.x(of: loop)
            marks = frame.veils(beside: line) + marks + frame.line(over: line)
        }
        for loop: RestingLoop in scene.restingLoops {
            marks += frame.restingLine(
                over: camera.x(of: loop.range),
                from: camera.view.margin,
                isLifted: loop.isLifted,
                isWaiting: loop.isWaiting
            )
        }
        frameLayer.show(marks, in: appearance)
        stickLayer.show(frame.stick(atX: 0), in: appearance)
        stickLayer.position.x = camera.x(of: scene.position)
    }
}
