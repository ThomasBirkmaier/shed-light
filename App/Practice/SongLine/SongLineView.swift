import Notation
import PracticeCore
import UIKit

/// The line of the song below the notes: the song around the place that plays in miniature, with the bars that repeat
/// in full color.
///
/// What the line looks like lies in `SongLineSheet` and in the package that draws the notes. This view only moves it.
final class SongLineView: FingerView {
    /// The measures of the line in points unless a comment says otherwise.
    private enum Metrics {
        /// The space above the drawing, and the space below it for the names.
        static let top: CGFloat = 9
        static let bottom: CGFloat = 25
        /// How far the ground of the loop reaches beyond the drawing.
        static let loopTop: CGFloat = 6
        static let loopBottom: CGFloat = 3
        /// How far beyond the line the sign for the loop goes on.
        static let loopReach: CGFloat = 9
        /// How far below the drawing the stick ends.
        static let stickBottom: CGFloat = 6
        /// How much of the color of the hits is left beside the loop, and in the whole song.
        static let opacityBesideLoop: Float = 0.42
        static let opacityInSong: Float = 0.6
    }

    /// Tells what the line shows now.
    var follow: () -> SongLineScene = { .start }
    /// What the line shows.
    var content: SongLineContent? {
        didSet {
            if content?.version != oldValue?.version {
                rebuild()
            } else {
                surface.session = content?.session
            }
        }
    }
    /// Tells whether the parts of the line glide to a new place.
    var hasMotion: Bool = true

    /// Turns the touches into a view of the song and into what the drummer wants.
    private let surface: SongLineSurface
    /// The whole song, pale.
    private let songWindow: CALayer = .init()
    /// The hits of the bars that the notes above show, in full color.
    private let shownWindow: CALayer = .init()
    /// The bars that repeat, in full color on their ground.
    private let loopWindow: CALayer = .init()
    /// The ground of the loop.
    private let loopGround: CALayer = .init()
    /// The lines at the sections and at every few bars.
    private let lines: CAShapeLayer = .init()
    /// The sign for the loop.
    private let loopLine: MarkLayer = .init()
    /// The sign for the loop of before, which does not repeat now.
    private let restingLine: MarkLayer = .init()
    /// The stick at the time that plays.
    private let stick: MarkLayer = .init()
    /// The names of the sections.
    private let labels: SongLineLabels = .init()
    /// Wakes the line for every frame.
    private lazy var clock: FrameClock = .init { [weak self] _, interval in self?.showFrame(after: interval) }
    /// The images of the song.
    private var sheet: SongLineSheet?
    /// The images for another width of a sixteenth note, until they are ready.
    private var nextSheet: SongLineSheet?
    /// The width of a sixteenth note in the last frame, and the one for which the lines are drawn, in points.
    private var lastScale: Double = 0
    private var linedScale: Double = 0
    /// The size for which the line is laid out.
    private var laidOutSize: CGSize = .zero
    /// How everything looks.
    private var look: Look = .init(scale: 1, appearance: .light)

    /// The height of the drawing.
    private var drawingHeight: CGFloat { max(0, bounds.height - Metrics.top - Metrics.bottom) }

    /// Creates an empty line.
    init() {
        let fingers: SongLineSurface = .init()
        surface = fingers
        super.init(fingers: fingers)
        for part: CALayer in [songWindow, shownWindow, loopWindow] {
            part.anchorPoint = .zero
            part.masksToBounds = true
        }
        for part: CALayer in [songWindow, lines, shownWindow, loopGround, loopWindow, loopLine, restingLine] {
            layer.addSublayer(part)
        }
        addSubview(labels)
        layer.addSublayer(stick)
        let looks: [UITrait] = [UITraitUserInterfaceStyle.self, UITraitDisplayScale.self]
        registerForTraitChanges(looks) { (view: Self, _: UITraitCollection) in
            view.rebuild()
        }
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        nil
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.size != laidOutSize else {
            return
        }
        if sheet != nil, bounds.height == laidOutSize.height {
            // The images stay, because only the view of the song changes.
            laidOutSize = bounds.size
            labels.frame = bounds
            surface.setWidth(bounds.width)
            showFrame(after: 0)
        } else {
            rebuild()
        }
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        clock.setRunning(window != nil)
    }

    /// Prepares everything for another song, another size or another look of the screen.
    private func rebuild() {
        laidOutSize = bounds.size
        sheet?.remove()
        nextSheet?.remove()
        sheet = nil
        nextSheet = nil
        lastScale = 0
        linedScale = 0
        look = Look(traitCollection)
        guard let content: SongLineContent, bounds.width > 0, drawingHeight > 0 else {
            return
        }
        updateScreen()
        surface.show(content.session, width: bounds.width, scene: follow())
        labels.frame = bounds
        labels.setSections(content.picture.sections)
        CATransaction.withoutAnimation {
            lines.fillColor = look.shade(of: .faintInk)
            loopGround.backgroundColor = look.shade(of: .loopGround)
            stick.show(
                Stick.marks(atX: 0, from: 0, to: Metrics.top + drawingHeight + Metrics.stickBottom),
                in: look.appearance
            )
        }
        showFrame(after: 0)
    }

    /// Shows what plays now.
    private func showFrame(after interval: TimeInterval) {
        guard let content: SongLineContent, surface.camera != nil else {
            return
        }
        let scene: SongLineScene = follow()
        updateScreen()
        surface.follow(scene, after: interval, hasMotion: hasMotion)
        guard let camera: SongLineCamera = surface.camera else {
            return
        }
        CATransaction.withoutAnimation {
            let position: Position = .init(sixteenths: scene.place)
            showSheets(for: camera, picture: content.picture)
            showLines(for: camera, song: content.session.song)
            showSong(for: camera, scene: scene)
            showLoop(for: camera, scene: scene)
            stick.position = CGPoint(x: camera.x(of: scene.place), y: 0)
            labels.show(
                through: camera,
                current: content.currentSection(at: position),
                bar: content.bar(at: position)
            )
        }
        lastScale = camera.layout.scale
    }

    /// Moves the images of the song, and orders new ones when they have another size for good.
    private func showSheets(for camera: SongLineCamera, picture: SongPicture) {
        let scale: Double = camera.layout.scale
        let isAtRest: Bool = scale == lastScale
        if (nextSheet ?? sheet)?.scale != scale, sheet == nil || isAtRest {
            nextSheet = SongLineSheet(
                of: picture,
                scale: scale,
                height: drawingHeight,
                look: look
            )
        }
        sheet?.show(camera.visible, scale: scale)
        nextSheet?.show(camera.visible, scale: scale)
        if let next: SongLineSheet = nextSheet, sheet == nil || next.isReady {
            sheet?.remove()
            songWindow.addSublayer(next.groundLayer)
            songWindow.addSublayer(next.paleLayer)
            shownWindow.addSublayer(next.shownLayer)
            loopWindow.addSublayer(next.loopLayer)
            sheet = next
            nextSheet = nil
        }
    }

    /// Moves the lines at the sections and at every few bars.
    private func showLines(for camera: SongLineCamera, song: Song) {
        let scale: Double = camera.layout.scale
        lines.position.x = camera.x(of: 0)
        guard scale != linedScale else {
            return
        }
        linedScale = scale
        lines.path = SongLineRuler(top: Metrics.top, base: Metrics.top + drawingHeight)
            .path(of: song, scale: scale)
    }

    /// Moves the pale picture of the song and the bars that the notes above show.
    private func showSong(for camera: SongLineCamera, scene: SongLineScene) {
        let isWholeSong: Bool = scene.loop == nil
        show(camera.visible, of: camera, in: songWindow)
        sheet?.paleLayer.opacity = isWholeSong ? Metrics.opacityInSong : Metrics.opacityBesideLoop
        guard let notes: Range<Double> = scene.notes, isWholeSong || scene.isAside else {
            shownWindow.isHidden = true
            return
        }
        shownWindow.isHidden = false
        show(notes, of: camera, in: shownWindow)
    }

    /// Moves the bars that repeat, their ground and their sign.
    private func showLoop(for camera: SongLineCamera, scene: SongLineScene) {
        let resting: [Mark] =
            scene.restingLoop.map { bars in sign(over: camera.x(of: bars), isResting: true) } ?? []
        restingLine.show(resting, in: look.appearance)
        let parts: [CALayer] = [loopGround, loopWindow, loopLine]
        for part: CALayer in parts {
            part.isHidden = camera.motion.loop == nil
            part.opacity = Float(camera.motion.loopOpacity)
        }
        guard let loop: Range<Double> = camera.motion.loop else {
            return
        }
        show(loop, of: camera, in: loopWindow)
        let line: Range<Double> = camera.x(of: loop)
        loopGround.frame = CGRect(
            x: line.lowerBound,
            y: Metrics.top - Metrics.loopTop,
            width: line.length,
            height: drawingHeight + Metrics.loopTop + Metrics.loopBottom
        )
        loopLine.show(sign(over: line, isResting: false), in: look.appearance)
    }

    /// Lets a window show a part of the song at its place.
    private func show(_ part: Range<Double>, of camera: SongLineCamera, in window: CALayer) {
        window.bounds = CGRect(
            x: part.lowerBound * camera.layout.scale,
            y: 0,
            width: part.length * camera.layout.scale,
            height: drawingHeight
        )
        window.position = CGPoint(x: camera.x(of: part.lowerBound), y: Metrics.top)
    }

    /// Returns the sign for a loop over a stretch of the line.
    private func sign(over line: Range<Double>, isResting: Bool) -> [Mark] {
        LoopLine.marks(
            over: line,
            y: Metrics.top - Metrics.loopTop,
            within: -Metrics.loopReach...bounds.width + Metrics.loopReach,
            isResting: isResting
        )
    }

    override func accessibilityIncrement() {
        handle(.perform(.skip(1)))
    }

    override func accessibilityDecrement() {
        handle(.perform(.skip(-1)))
    }
}
