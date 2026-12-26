import Notation
import PracticeCore
import UIKit

/// The recording of a song over its notes, with the lines of the bars and beats through both: the hits of a song whose
/// notes lie right stand on the same lines as the notes.
final class MatchView: FingerView {
    /// The measures of the picture in points unless a comment says otherwise.
    private enum Metrics {
        /// The upper end of the stick.
        static let stickTop: Double = 4
        /// How much of the color of the text the recording has, from 0 to 1.
        static let soundOpacity: CGFloat = 0.75
        /// The size of the names, and how much of the ground behind them hides the picture, from 0 to 1.
        static let nameSize: CGFloat = 12
        static let nameOpacity: CGFloat = 0.82
    }

    /// The notes of some bars that are drawn already, from the start of each bar on.
    private struct Drawn {
        /// The width of a second and the height of the notes for which they are drawn, in points.
        var scale: Double = 0
        var height: Double = 0
        /// The marks by the index of their bar.
        var bars: [Int: [Mark]] = [:]
    }

    /// Tells what the picture shows at a time on the clock of the display.
    var follow: (TimeInterval) -> MatchScene = { _ in .start }
    /// What the picture shows.
    var content: MatchContent? {
        didSet {
            if content != oldValue {
                surface.song = content?.song
                soundName.text = content?.soundName
                drawn = Drawn()
                setNeedsLayout()
                setNeedsDisplay()
            }
        }
    }

    /// Turns the touches into a view of the song and into what the drummer wants.
    private let surface: MatchSurface
    /// The names of the halves.
    private let soundName: UILabel = .init()
    private let notesName: UILabel = .init()
    /// What the picture showed last.
    private var shownCamera: MatchCamera?
    /// The notes that are drawn already.
    private var drawn: Drawn = .init()
    /// Wakes the picture for every frame.
    private lazy var clock: FrameClock = .init { [weak self] time, _ in self?.showFrame(at: time) }

    /// Creates an empty picture.
    init() {
        let fingers: MatchSurface = .init()
        surface = fingers
        super.init(fingers: fingers)
        backgroundColor = .stage
        contentMode = .redraw
        notesName.text = "Notes"
        for name: UILabel in [soundName, notesName] {
            name.font = .systemFont(ofSize: Metrics.nameSize, weight: .semibold)
            name.textColor = .mutedInk
            name.backgroundColor = .stage.withAlphaComponent(Metrics.nameOpacity)
            addSubview(name)
        }
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: Self, _: UITraitCollection) in
            view.setNeedsDisplay()
        }
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        nil
    }

    /// Keeps the page still while a finger moves something in the picture: neither its list nor the way back takes the
    /// finger.
    override func gestureRecognizerShouldBegin(_ recognizer: UIGestureRecognizer) -> Bool {
        recognizer.view === self
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        surface.camera.size = bounds.size
        soundName.sizeToFit()
        notesName.sizeToFit()
        soundName.frame.origin = .zero
        notesName.frame.origin = CGPoint(x: 0, y: bounds.midY + 1)
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        clock.setRunning(window != nil)
    }

    override func draw(_: CGRect) {
        guard let context: CGContext = UIGraphicsGetCurrentContext(), let content: MatchContent else {
            return
        }
        let camera: MatchCamera = surface.camera
        let drawing: MatchDrawing = .init(camera: camera)
        let lines: MatchDrawing.Lines = drawing.lines(of: content.song)
        context.setFillColor(UIColor.hairline.cgColor)
        context.fill(lines.beats.map { x in CGRect(drawing.line(atX: x)) })
        context.fill(CGRect(x: 0, y: camera.middle, width: bounds.width, height: 1))
        context.setFillColor(UIColor.faintInk.cgColor)
        context.fill(lines.bars.map { x in CGRect(drawing.line(atX: x)) })
        if let outline: SoundOutline = content.outline {
            context.setFillColor(UIColor.ink.withAlphaComponent(Metrics.soundOpacity).cgColor)
            context.fill(drawing.sound(of: outline).map(CGRect.init))
        }
        drawNotes(of: content, bars: drawing.bars(of: content.song), in: context)
        MarkPainter.draw(
            Stick.marks(atX: camera.center, from: Metrics.stickTop, to: bounds.height),
            in: context,
            appearance: Look(traitCollection).appearance
        )
    }

    /// Draws the notes in the lower half.
    private func drawNotes(of content: MatchContent, bars: ClosedRange<Int>, in context: CGContext) {
        let camera: MatchCamera = surface.camera
        let top: Double = camera.middle + MatchCamera.Metrics.notesTop
        let height: Double = camera.size.height - MatchCamera.Metrics.notesBottom - top
        if drawn.scale != camera.scale || drawn.height != height {
            drawn = Drawn(scale: camera.scale, height: height)
        }
        drawn.bars = drawn.bars.filter { entry in bars.contains(entry.key) }
        let tempo: TempoMap = content.song.tempoMap
        for index: Int in bars {
            let start: Double = tempo.seconds(at: content.song.practiceBars[index].range.lowerBound)
            let marks: [Mark] =
                drawn.bars[index]
                ?? content.picture.miniature.hits(ofBar: index, height: height) { sixteenths in
                    (tempo.seconds(at: Position(sixteenths: sixteenths)) - start) * camera.scale
                }
            drawn.bars[index] = marks
            context.saveGState()
            context.translateBy(x: camera.x(of: start), y: top)
            MarkPainter.draw(marks, in: context, appearance: Look(traitCollection).appearance)
            context.restoreGState()
        }
    }

    /// Shows what the drummer hears when a frame appears.
    private func showFrame(at time: TimeInterval) {
        surface.camera.scene = follow(time)
        // A finger changes the camera between two frames.
        if surface.camera != shownCamera {
            shownCamera = surface.camera
            setNeedsDisplay()
        }
    }
}
