import Notation
import UIKit

/// The stage: it shows the notes that play and follows the music with every frame of the display.
final class NotesView: FingerView {
    /// The space between the names of the drums and the notes, in points.
    private static let nameGap: CGFloat = 4
    /// The part of the present view that the stage draws in advance on both sides.
    private static let nearBefore: Double = 0.3
    private static let nearAfter: Double = 1
    /// The difference of two sizes of the notes below which their images look the same.
    private static let smallestStretch: Double = 0.001

    /// Tells what the stage shows at a time on the clock of the display.
    var follow: (TimeInterval) -> StageMoment = { _ in
        StageMoment(scene: .start, isSounding: false)
    }
    /// Takes what each frame showed: the view of the song, the time of the frame, the time between two frames, and
    /// whether the song sounds.
    var showed: (NotesCamera, TimeInterval, TimeInterval, Bool) -> Void = { _, _, _, _ in
        // Set by the screen that shows the stage.
    }
    /// What the stage shows.
    var content: NotesContent? {
        didSet {
            if content != oldValue {
                rebuild(isNewSong: content?.version != oldValue?.version)
            }
        }
    }
    /// How many times larger than usual the drummer wanted the notes of a whole song the last time.
    var openingZoom: Double = 1
    /// Tells whether the notes glide to another part of the song instead of appearing there.
    var hasMotion: Bool = true

    /// Turns the touches into a view of the song and into what the drummer wants.
    private let surface: NotesSurface

    /// The part of the stage beside the names of the drums.
    private let board: UIView = .init()
    /// The names of the sections.
    private let sections: SectionNames = .init()
    /// The names of the drums.
    private let names: NamesView = .init()
    /// The line for the loop, the veils and the stick.
    private let overlay: NotesOverlay = .init()
    /// Wakes the stage for every frame.
    private lazy var clock: FrameClock = .init { [weak self] time, interval in
        self?.showFrame(at: time, after: interval)
    }
    /// The images of the notes, or nothing without a song.
    private var sheet: NotesSheet?
    /// Draws the images.
    private var plan: NotesPlan?
    /// Counts how often the plan changed, so that a late drawing can tell that it is outdated.
    private var generation: Int = 0
    /// Tells whether the notes are drawn in another size at the moment.
    private var isRedrawing: Bool = false
    /// The time at which the last frame appeared or will appear.
    private var lastFrameTime: TimeInterval = 0
    /// The size for which everything is laid out.
    private var laidOutSize: CGSize = .zero

    /// Creates an empty stage.
    init() {
        let fingers: NotesSurface = .init()
        surface = fingers
        super.init(fingers: fingers)
        backgroundColor = .stage
        board.isUserInteractionEnabled = false
        board.clipsToBounds = true
        board.addSubview(sections)
        board.layer.addSublayer(overlay.layer)
        for view: UIView in [board, names] {
            addSubview(view)
        }
        let looks: [UITrait] = [UITraitUserInterfaceStyle.self, UITraitDisplayScale.self]
        registerForTraitChanges(looks) { (view: Self, _: UITraitCollection) in
            view.rebuild(isNewSong: false)
        }
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        nil
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        if bounds.size != laidOutSize {
            rebuild(isNewSong: false)
        }
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        clock.setRunning(window != nil)
    }

    /// Shows what the drummer hears when a frame appears.
    ///
    /// - Parameters:
    ///   - time: The time on the clock of the display at which the frame appears.
    ///   - interval: The time between two frames.
    func showFrame(at time: TimeInterval, after interval: TimeInterval) {
        lastFrameTime = time
        let moment: StageMoment = follow(time)
        surface.follow(moment.scene, after: interval, hasMotion: hasMotion)
        guard let camera: NotesCamera = surface.camera, let sheet: NotesSheet else {
            return
        }
        showed(camera, time, interval, moment.isSounding)
        redraw(for: camera)
        if !isRedrawing {
            sheet.keep(camera.window, near: near(camera, loop: moment.scene.loop))
        }
        show(moment, through: camera)
    }

    /// Shows a moment through the present sheet.
    private func show(_ moment: StageMoment, through camera: NotesCamera) {
        guard let sheet: NotesSheet, let plan: NotesPlan else {
            return
        }
        let top: Double = surface.top
        let position: Double = moment.scene.position
        CATransaction.withoutAnimation {
            sheet.show(
                through: camera,
                top: top,
                position: camera.window.contains(position) ? position : nil,
                isSounding: moment.isSounding
            )
            overlay.show(
                moment.scene,
                through: camera,
                frame: StageFrame(limits: Double(board.frame.minX)...bounds.width, height: sheet.height),
                top: top,
                appearance: plan.look.appearance
            )
            sections.place(below: top) { time in camera.x(of: time) }
        }
    }

    /// The parts of the song that may come into view next: those beside the present view, and the start of the loop.
    private func near(_ camera: NotesCamera, loop: Range<Double>?) -> [Range<Double>] {
        let shown: Range<Double> = camera.restingWindow
        let beside: Range<Double> =
            shown.lowerBound - Self.nearBefore * shown.length..<shown.upperBound + Self.nearAfter
            * shown.length
        let start: Double = loop?.lowerBound ?? shown.lowerBound
        return [beside, start..<start + shown.length]
    }

    /// Draws the notes anew if they got another size; until then their images are stretched.
    private func redraw(for camera: NotesCamera) {
        guard let plan: NotesPlan, let sheet: NotesSheet, !isRedrawing,
            abs(camera.scale / sheet.scale - 1) > Self.smallestStretch
        else {
            return
        }
        isRedrawing = true
        let start: Int = generation
        let margin: Double = camera.window.length * Self.nearBefore
        let range: Range<Double> = camera.window.lowerBound - margin..<camera.window.upperBound + margin
        Task { [weak self] in
            let drawing: (layout: StageLayout, canvases: [Int: RowCanvas]) = await plan.drawAside(
                scale: camera.scale,
                range: range
            )
            guard let self, generation == start else {
                return
            }
            isRedrawing = false
            show(NotesSheet(plan: plan, layout: drawing.layout, canvases: drawing.canvases))
        }
    }

    /// Puts a sheet on the stage in the place of the present one.
    private func show(_ new: NotesSheet) {
        CATransaction.withoutAnimation {
            sheet?.remove()
            board.layer.insertSublayer(new.groundLayer, at: 0)
            board.layer.insertSublayer(new.hitsLayer, above: new.groundLayer)
        }
        sheet = new
        surface.top = max(0, (bounds.height - new.height).half)
        if let camera: NotesCamera = surface.camera {
            show(follow(max(CACurrentMediaTime(), lastFrameTime)), through: camera)
        }
    }

    /// Prepares everything for another song, another size, another style or another look of the screen.
    private func rebuild(isNewSong: Bool) {
        laidOutSize = bounds.size
        generation += 1
        isRedrawing = false
        guard let content: NotesContent, bounds.width > 0, bounds.height > 0 else {
            sheet?.remove()
            sheet = nil
            plan = nil
            return
        }
        let stage: Stage = .init(width: bounds.width, height: bounds.height)
        let left: CGFloat = content.style.namesWidth - Self.nameGap
        board.frame = CGRect(x: left, y: 0, width: bounds.width - left, height: bounds.height)
        board.bounds.origin.x = left
        sections.frame = bounds
        let moment: StageMoment = follow(max(CACurrentMediaTime(), lastFrameTime))
        surface.show(
            content.picture.song,
            on: stage,
            style: content.style,
            scene: moment.scene,
            zoom: isNewSong || surface.camera == nil ? openingZoom : nil
        )
        guard let camera: NotesCamera = surface.camera else {
            return
        }
        let newPlan: NotesPlan = .init(
            song: content.picture.song,
            visibility: content.visibility,
            style: content.style,
            stage: stage,
            look: Look(traitCollection)
        )
        plan = newPlan
        let drawing: (layout: StageLayout, canvases: [Int: RowCanvas]) = newPlan.draw(
            scale: camera.scale,
            range: camera.window
        )
        show(NotesSheet(plan: newPlan, layout: drawing.layout, canvases: drawing.canvases))
        if isNewSong {
            sections.setSections(of: content.picture)
        }
        if let canvas: RowCanvas = sheet?.canvas {
            names.show(canvas)
            names.place(below: surface.top)
        }
    }
}
