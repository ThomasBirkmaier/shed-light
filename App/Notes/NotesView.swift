import Notation
import PracticeCore
import UIKit

/// The stage: it shows the row of notes that plays and follows the music with every frame of the display.
final class NotesView: PedalView {
    /// Tells what the drummer hears at a time on the clock of the display.
    var follow: (TimeInterval) -> Moment = { _ in
        Moment(phase: .stopped, position: .zero, finishedRounds: 0, round: nil)
    }
    /// Counts each frame: its time, the time between two frames, and whether the song plays.
    var count: (TimeInterval, TimeInterval, Bool) -> Void = { _, _, _ in
        // Set by the screen that shows the stage.
    }
    /// What the stage shows.
    var content: NotesContent? {
        didSet {
            if content != oldValue {
                rebuild()
            }
        }
    }

    /// Tells whether the next row slides onto the stage instead of appearing there.
    var hasMotion: Bool = true

    /// Reads the touches on the stage.
    private(set) var gestures: StageGestureReader?

    /// The row that stands on the stage.
    private var rowView: RowView = .init()
    /// The row that leaves the stage while the next one enters.
    private var leavingView: RowView = .init()
    /// The names of the drums, which stand still when the row changes.
    private let namesView: NamesView = .init()
    /// The way of the rows while the row changes.
    private var slide: RowSlide?
    /// Wakes the stage for every frame.
    private lazy var clock: FrameClock = .init { [weak self] time, interval in
        self?.showFrame(at: time, after: interval)
    }
    /// The rows of the content for the present size.
    private var layout: StageLayout?
    /// The index of the row on the stage.
    private var rowIndex: Int?
    /// The rows that are already drawn, by their index.
    private var canvases: [Int: RowCanvas] = [:]
    /// The size for which the rows are laid out.
    private var laidOutSize: CGSize = .zero
    /// Counts how often the content was split into rows, so that a late drawing can tell that it is outdated.
    private var generation: Int = 0

    /// Creates an empty stage.
    init() {
        super.init(frame: .zero)
        backgroundColor = UIColor(resource: .stage)
        clipsToBounds = true
        for view: UIView in [leavingView, rowView, namesView] {
            addSubview(view)
        }
        gestures = StageGestureReader(stage: self)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        nil
    }

    /// Draws a row away from the main thread, so that no frame waits for it.
    @concurrent
    nonisolated private static func draw(
        _ row: Row,
        style: NotationStyle,
        scale: CGFloat
    ) async -> RowCanvas {
        RowCanvas(row: row, style: style, scale: scale)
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

    /// Shows what the drummer hears when a frame appears.
    ///
    /// - Parameters:
    ///   - time: The time on the clock of the display at which the frame appears.
    ///   - interval: The time between two frames.
    func showFrame(at time: TimeInterval, after interval: TimeInterval) {
        let moment: Moment = follow(time)
        show(moment, at: time)
        count(time, interval, moment.phase == .playing)
    }

    /// Returns the time of the song at a place on the stage.
    func position(at point: CGPoint) -> PracticeCore.Position? {
        guard let rowIndex: Int else {
            return nil
        }
        return layout?.position(atX: point.x, inRow: rowIndex).map(Position.init(sixteenths:))
    }

    /// Marks a stretch of the song, or nothing.
    func select(_ range: PositionRange?) {
        rowView.select(range?.sixteenths)
    }

    /// Shows one moment of the song.
    ///
    /// - Parameters:
    ///   - moment: What the drummer hears.
    ///   - time: The time on the clock of the display at which the frame appears.
    private func show(_ moment: Moment, at time: TimeInterval) {
        guard let layout: StageLayout, !layout.rows.isEmpty else {
            return
        }
        let position: Double = min(
            max(moment.position.sixteenths, layout.rows[0].range.lowerBound),
            layout.rows[layout.rows.count - 1].range.upperBound
        )
        let index: Int = layout.row(at: position)
        if index != rowIndex {
            turn(to: index, of: layout, at: moment.phase == .playing ? time : nil)
        }
        rowView.show(position, isPlaying: moment.phase == .playing)
        move(at: time)
    }

    /// Splits the content into rows again.
    private func rebuild() {
        laidOutSize = bounds.size
        generation += 1
        rowIndex = nil
        canvases = [:]
        guard let content: NotesContent, bounds.width > 0, bounds.height > 0 else {
            layout = nil
            return
        }
        layout = content.layout(width: bounds.width, height: bounds.height)
        let time: TimeInterval = CACurrentMediaTime()
        show(follow(time), at: time)
    }

    /// Puts another row on the stage.
    ///
    /// - Parameters:
    ///   - index: The index of the row.
    ///   - layout: The rows.
    ///   - time: The time at which the song plays on into the row, or nothing if the drummer jumps there.
    private func turn(to index: Int, of layout: StageLayout, at time: TimeInterval?) {
        guard let style: NotationStyle = content?.style else {
            return
        }
        let row: Row = layout.rows[index]
        let canvas: RowCanvas =
            canvases[index] ?? RowCanvas(row: row, style: style, scale: traitCollection.displayScale)
        slide = nil
        if hasMotion, index - 1 == rowIndex, let time: TimeInterval, let old: RowCanvas = rowView.canvas {
            let start: Double = row.range.lowerBound
            slide = RowSlide(start: time, distance: old.picture.x(of: start) - canvas.picture.x(of: start))
            swap(&rowView, &leavingView)
            bringSubviewToFront(rowView)
            bringSubviewToFront(namesView)
        }
        rowIndex = index
        rowView.show(canvas)
        namesView.show(canvas)
        drawRow(after: index, of: layout, style: style)
    }

    /// Draws the row that follows another one in advance and forgets all rows but these two.
    private func drawRow(after index: Int, of layout: StageLayout, style: NotationStyle) {
        let next: Int = (index + 1) % layout.rows.count
        canvases = canvases.filter { drawn in drawn.key == next }
        canvases[index] = rowView.canvas
        guard canvases[next] == nil else {
            return
        }
        let row: Row = layout.rows[next]
        let scale: CGFloat = traitCollection.displayScale
        let start: Int = generation
        Task {
            let canvas: RowCanvas = await Self.draw(row, style: style, scale: scale)
            if rowIndex == index, generation == start {
                canvases[next] = canvas
            }
        }
    }

    /// Puts the rows where they are at a time: the new one follows the old one to the left.
    private func move(at time: TimeInterval) {
        let shift: CGFloat = slide?.shift(at: time) ?? 0
        rowView.isHidden = false
        rowView.place(in: bounds, shift: shift)
        namesView.place(in: bounds)
        leavingView.isHidden = shift <= 0
        if let slide: RowSlide, shift > 0 {
            leavingView.place(in: bounds, shift: shift - slide.distance)
        } else {
            slide = nil
        }
    }
}
