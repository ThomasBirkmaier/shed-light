import Notation
import PracticeCore
import UIKit

/// The line of the song below the notes: the whole song in miniature, with the bars that repeat in full color.
///
/// What the line looks like lies in `SongLineSheet` and in the package that draws the notes. This view only moves it.
final class SongLineView: FingerView {
    /// The measures of the line in points unless a comment says otherwise.
    private enum Metrics {
        /// The space above the drawing, and the space below it for the numbers and the names.
        static let top: CGFloat = 9
        static let bottom: CGFloat = 38
        /// How far the ground of the loop reaches beyond the drawing.
        static let loopTop: CGFloat = 6
        static let loopBottom: CGFloat = 3
        /// How far beyond the line the sign for the loop goes on.
        static let loopReach: CGFloat = 9
        /// How far below the drawing the stick ends.
        static let stickBottom: CGFloat = 6
        /// How far the line at a section reaches above and below the drawing.
        static let sectionTop: CGFloat = 3
        static let sectionBottom: CGFloat = 9
        /// The number of bars between two marks, and the height of a mark.
        static let countedBars: Int = 4
        static let countHeight: CGFloat = 4
        static let lineWidth: CGFloat = 1
        /// The width of a bar from which there is room for the marks.
        static let countedBarWidth: Double = 2.2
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
    /// The signs for bars that do not repeat now: for the loop of before, and for one that grows out of a finger.
    private let otherLines: MarkLayer = .init()
    /// The stick at the time that plays.
    private let stick: MarkLayer = .init()
    /// The names of the sections and the numbers of the fills.
    private let labels: SongLineLabels = .init()
    /// Wakes the line for every frame.
    private lazy var clock: FrameClock = .init { [weak self] _, interval in self?.showFrame(after: interval) }
    /// The images of the song.
    private var sheet: SongLineSheet?
    /// The images for another width of the bars, until they are ready.
    private var nextSheet: SongLineSheet?
    /// The fill and the section that stand out.
    private var chosenFill: SpotID?
    private var chosenSection: Int?
    /// The width of a bar in the last frame, and the one for which the lines are drawn, in points.
    private var lastBarWidth: Double = 0
    private var linedBarWidth: Double = 0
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
        for part: CALayer in [songWindow, lines, shownWindow, loopGround, loopWindow, loopLine, otherLines] {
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
        if bounds.size != laidOutSize {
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
        chosenSection = nil
        lastBarWidth = 0
        linedBarWidth = 0
        look = Look(traitCollection)
        guard let content: SongLineContent, bounds.width > 0, drawingHeight > 0 else {
            return
        }
        surface.base = Metrics.top + drawingHeight
        surface.show(content.session, width: bounds.width, scene: follow())
        labels.frame = bounds
        labels.drawingHeight = Metrics.top + drawingHeight
        labels.setSong(content.session.song)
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
        surface.follow(scene, after: interval, hasMotion: hasMotion)
        guard let camera: SongLineCamera = surface.camera else {
            return
        }
        CATransaction.withoutAnimation {
            select(
                fill: content.chosenFill,
                section: content.currentSection(at: content.session.song.position(atBarPlace: scene.place))
            )
            showSheets(for: camera, song: content.picture.miniature)
            showLines(for: camera, song: content.session.song)
            showSong(for: camera, scene: scene)
            showLoop(for: camera, scene: scene)
            stick.position = CGPoint(x: camera.x(of: scene.place), y: 0)
            labels.place(chosen: content.chosenFill) { place in camera.x(of: place) }
        }
        lastBarWidth = camera.motion.barWidth
    }

    /// Lets the chosen fill and the current section stand out.
    private func select(fill: SpotID?, section: Int) {
        if chosenFill != fill || chosenSection != section {
            chosenFill = fill
            chosenSection = section
            labels.select(fill: fill, section: section)
        }
    }

    /// Moves the images of the song, and orders new ones when the bars have another width for good.
    private func showSheets(for camera: SongLineCamera, song: Miniature) {
        let barWidth: Double = camera.motion.barWidth
        let isAtRest: Bool = barWidth == lastBarWidth
        if (nextSheet ?? sheet)?.barWidth != barWidth, sheet == nil || isAtRest {
            nextSheet = SongLineSheet(
                of: song,
                barCount: camera.layout.barCount,
                barWidth: barWidth,
                height: drawingHeight,
                look: look
            )
        }
        sheet?.show(camera.visible, barWidth: barWidth)
        nextSheet?.show(camera.visible, barWidth: barWidth)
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
        let barWidth: Double = camera.motion.barWidth
        lines.position.x = camera.x(of: 0)
        guard barWidth != linedBarWidth else {
            return
        }
        linedBarWidth = barWidth
        let base: CGFloat = Metrics.top + drawingHeight
        let path: CGMutablePath = .init()
        for section: Section in song.sections {
            let step: Int = barWidth > Metrics.countedBarWidth ? Metrics.countedBars : .max
            for index: Int in stride(from: 0, to: section.bars.count, by: step) {
                let isStart: Bool = index == 0
                let top: CGFloat = isStart ? Metrics.top - Metrics.sectionTop : base
                let end: CGFloat = base + (isStart ? Metrics.sectionBottom : Metrics.countHeight)
                path.addRect(
                    CGRect(
                        x: Double(section.bars.lowerBound + index) * barWidth - Metrics.lineWidth.half,
                        y: top,
                        width: Metrics.lineWidth,
                        height: end - top
                    )
                )
            }
        }
        lines.path = path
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
        var others: [Mark] = []
        if let resting: Range<Double> = scene.restingLoop {
            others = sign(over: camera.x(of: resting), isResting: true)
        }
        if let grown: Range<Double> = surface.growingLine {
            others += sign(over: grown, isResting: false)
        }
        otherLines.show(others, in: look.appearance)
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

    /// Lets a window show some bars at their place.
    private func show(_ bars: Range<Double>, of camera: SongLineCamera, in window: CALayer) {
        let start: Double = bars.lowerBound * camera.motion.barWidth
        window.bounds = CGRect(
            x: start,
            y: 0,
            width: bars.length * camera.motion.barWidth,
            height: drawingHeight
        )
        window.position = CGPoint(x: camera.x(of: bars.lowerBound), y: Metrics.top)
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
