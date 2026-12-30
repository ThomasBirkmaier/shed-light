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
        /// How far above the drawing the sign for the loop lies, and how far beyond the line it goes on.
        static let loopTop: CGFloat = 6
        static let loopReach: CGFloat = 9
        /// How much higher the sign of bars lies that do not repeat while others at the same place do.
        static let lift: Double = 5.5
        /// How far below the drawing the stick ends.
        static let stickBottom: CGFloat = 4
        /// How much of the color of the hits is left beside the loop, and in the whole song.
        static let opacityBesideLoop: Double = 0.42
        static let opacityInSong: Double = 0.6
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
    /// The picture of the song.
    private let windows: SongLineWindows = .init()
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
    /// The size for which the line is laid out.
    private var laidOutSize: CGSize = .zero
    /// The empty room at the lower edge of the line in points.
    private let foot: CGFloat
    /// How everything looks.
    private var look: Look = .init(scale: 1, appearance: .light)

    /// The heights of the parts of the line.
    private var heights: SongLineHeights { .init(line: bounds.height, foot: foot) }

    /// Creates an empty line.
    ///
    /// - Parameter foot: The empty room at its lower edge in points.
    init(foot: CGFloat) {
        let fingers: SongLineSurface = .init()
        surface = fingers
        self.foot = foot
        super.init(fingers: fingers)
        for part: CALayer in [windows.layer, loopLine, restingLine] {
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
        if !windows.isEmpty, bounds.height == laidOutSize.height {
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
        look = Look(traitCollection)
        windows.reset(heights: heights, look: look)
        guard let content: SongLineContent, bounds.width > 0, heights.drawing > 0 else {
            return
        }
        updateScreen()
        surface.show(content.session, width: bounds.width, scene: follow())
        labels.frame = bounds
        labels.setSections(
            content.picture.sections,
            scale: surface.camera?.layout.scale ?? 1,
            end: heights.namesEnd
        )
        CATransaction.withoutAnimation {
            stick.show(
                Stick.marks(atX: 0, from: 0, to: heights.base + Metrics.stickBottom),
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
            windows.show(content.picture, through: camera, look: look)
            showSong(for: camera, scene: scene)
            showLoop(for: camera, scene: scene)
            stick.position = CGPoint(x: camera.x(of: scene.place), y: 0)
            labels.show(
                through: camera,
                current: content.currentSection(at: position),
                bar: content.bar(at: position)
            )
        }
    }

    /// Moves the pale picture of the song and the parts of it that stand out without a loop.
    private func showSong(for camera: SongLineCamera, scene: SongLineScene) {
        let isWholeSong: Bool = scene.loop == nil
        windows.showSong(
            through: camera,
            opacity: isWholeSong ? Metrics.opacityInSong : Metrics.opacityBesideLoop
        )
        windows.showNotes(isWholeSong || scene.isAside ? scene.notes : nil, through: camera)
        windows.showTouched(surface.touchedPart, through: camera)
    }

    /// Moves the bars that repeat and the signs for all loops.
    private func showLoop(for camera: SongLineCamera, scene: SongLineScene) {
        let resting: [Mark] = scene.restingLoops.flatMap { loop in
            sign(
                over: camera.x(of: loop.range),
                lift: loop.isLifted ? Metrics.lift : 0,
                state: loop.isWaiting ? .waits : .rests
            )
        }
        restingLine.show(resting, in: look.appearance)
        let motion: SongLineMotion = camera.motion
        windows.showLoop(motion.loop, through: camera, opacity: motion.loopOpacity)
        loopLine.isHidden = motion.loop == nil
        loopLine.opacity = Float(motion.loopOpacity)
        if let loop: Range<Double> = motion.loop {
            loopLine.show(sign(over: camera.x(of: loop), lift: 0, state: .repeats), in: look.appearance)
        }
    }

    /// Returns the sign for a loop over a stretch of the line.
    ///
    /// - Parameters:
    ///   - line: The left and the right end of the loop.
    ///   - lift: How much higher than usual the sign lies.
    ///   - state: What the loop does.
    /// - Returns: The marks.
    private func sign(over line: Range<Double>, lift: Double, state: LoopLine.State) -> [Mark] {
        LoopLine.marks(
            over: line,
            y: heights.top - Metrics.loopTop - lift,
            within: -Metrics.loopReach...bounds.width + Metrics.loopReach,
            state: state
        )
    }

    override func accessibilityActivate() -> Bool {
        // Otherwise VoiceOver taps the middle of the line, where another section can lie than the one that it names.
        surface.tapPresentSection()
        return true
    }

    override func accessibilityIncrement() {
        handle(.perform(.skip(1)))
    }

    override func accessibilityDecrement() {
        handle(.perform(.skip(-1)))
    }
}
