import Notation
import PracticeCore
import UIKit

/// The whole song on one screen: every section starts a line, and every bar shows its hits.
final class OverviewView: PedalView {
    /// The measures of the overview in points unless a comment says otherwise.
    private enum Metrics {
        /// How long the bars take to their new size, in seconds.
        static let zoomTime: TimeInterval = 0.26
        /// How long the overview stays where a finger left it while the song plays, in seconds.
        static let patience: TimeInterval = 2.5
        /// The place of the line that plays after the overview followed it, as a share of the height.
        static let followedPlace: CGFloat = 0.25
        /// How near to the edge a finger that marks scrolls the overview, and how far with each frame.
        static let scrollEdge: CGFloat = 26
        static let scrollStep: CGFloat = 7
        /// The height of the lower edge that fades out while more lines follow.
        static let fadeHeight: CGFloat = 28
    }

    /// Tells what the drummer hears at a time on the clock of the display.
    var follow: (TimeInterval) -> Moment = { _ in
        Moment(phase: .stopped, position: .zero, finishedRounds: 0, round: nil)
    }
    /// Takes what the drummer wants.
    var send: (OverviewGesture) -> Void = { _ in
        // Set by the screen that shows the overview.
    }
    /// What the overview shows.
    var content: OverviewContent? {
        didSet {
            if content != oldValue {
                update(from: oldValue)
            }
        }
    }
    /// Tells whether the bars move to their new places instead of jumping there.
    var hasMotion: Bool = true
    /// The place on the screen that stays where it is when the bars change their size.
    var zoomFocus: CGPoint?
    /// The time of the last touch.
    var lastTouch: TimeInterval = 0

    /// Scrolls the page.
    let scrollView: OverviewScrollView = .init()
    /// Everything that scrolls.
    let page: OverviewPage = .init()
    /// The places of the bars.
    private(set) var map: SongMap?

    /// Tells whether the page is higher than the screen.
    var canScroll: Bool { scrollView.contentSize.height > scrollView.bounds.height + 1 }

    /// Covers the lower edge while more lines follow, so that no name looks cut off.
    private let fadeLayer: CAGradientLayer = .init()
    /// The size for which the page is laid out.
    private var laidOutSize: CGSize = .zero
    /// The bar that plays.
    private var playedBar: Int = 0
    /// Reads the touches on the overview.
    private var gestures: OverviewGestureReader?
    /// Wakes the overview for every frame.
    private lazy var clock: FrameClock = .init { [weak self] time, _ in self?.show(at: time) }

    /// The bar that stays where it is when no finger says otherwise: the middle of the mark, or the one that plays.
    private var middleBar: Int {
        guard let bars: ClosedRange<Int> = content?.selection else {
            return playedBar
        }
        return bars[bars.index(bars.startIndex, offsetBy: (bars.count - 1) / (1 + 1))]
    }

    /// Creates an empty overview.
    init() {
        super.init(frame: .zero)
        backgroundColor = UIColor(resource: .stage)
        clipsToBounds = true
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.contentInsetAdjustmentBehavior = .never
        scrollView.indicatorStyle = .white
        scrollView.delaysContentTouches = false
        addSubview(scrollView)
        scrollView.addSubview(page)
        let ground: UIColor = .init(resource: .stage)
        fadeLayer.colors = [ground.withAlphaComponent(0).cgColor, ground.cgColor]
        layer.addSublayer(fadeLayer)
        gestures = OverviewGestureReader(overview: self)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        nil
    }

    /// Changes layers at once, without the motion that Core Animation adds.
    private static func withoutMotion(_ change: () -> Void) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        change()
        CATransaction.commit()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        scrollView.frame = bounds
        Self.withoutMotion {
            fadeLayer.frame = CGRect(
                x: 0,
                y: bounds.height - Metrics.fadeHeight,
                width: bounds.width,
                height: Metrics.fadeHeight
            )
        }
        if bounds.size != laidOutSize {
            laidOutSize = bounds.size
            layOut(isAnimated: false)
        }
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        clock.setRunning(window != nil)
    }

    /// Returns the bar at a place on the page.
    func bar(at point: CGPoint) -> Int {
        map?.bar(atX: point.x, y: point.y) ?? 0
    }

    /// Takes over a changed content.
    private func update(from old: OverviewContent?) {
        guard let content: OverviewContent else {
            return
        }
        if content.version != old?.version || content.sections != old?.sections {
            page.makeBars(for: content)
        }
        if content.hasSamePlaces(as: old) {
            Self.withoutMotion { page.showSelection(content.selection, on: map) }
        } else {
            layOut(isAnimated: old != nil && hasMotion)
        }
    }

    /// Gives every bar its place, and keeps the bar in the focus where it is.
    private func layOut(isAnimated: Bool) {
        guard let content: OverviewContent, bounds.width > 0, bounds.height > 0 else {
            return
        }
        let new: SongMap = content.map(width: bounds.width, height: bounds.height)
        let offset: CGFloat = scrollOffset(on: new, from: map)
        let jump: CGFloat = offset - scrollView.contentOffset.y
        map = new
        send(.learnLevels(new.levels))
        CATransaction.begin()
        CATransaction.setDisableActions(!isAnimated)
        CATransaction.setAnimationDuration(Metrics.zoomTime)
        CATransaction.setAnimationTimingFunction(CAMediaTimingFunction(name: .easeOut))
        if isAnimated {
            page.slide(from: jump)
        }
        page.placeBars(on: new)
        scrollView.contentSize = CGSize(width: bounds.width, height: new.height)
        page.frame = CGRect(origin: .zero, size: scrollView.contentSize)
        scrollView.contentOffset.y = offset
        CATransaction.commit()
        zoomFocus = nil
        page.makeLabels(for: content, on: new)
        Self.withoutMotion { page.showSelection(content.selection, on: new) }
        drawPictures()
    }

    /// Returns how far the page scrolls so that the bar in the focus stays where it is.
    private func scrollOffset(on new: SongMap, from old: SongMap?) -> CGFloat {
        guard let old: SongMap, !old.bars.isEmpty, !new.bars.isEmpty else {
            return 0
        }
        let offset: CGFloat = scrollView.contentOffset.y
        let bar: Int = zoomFocus.map { point in old.bar(atX: point.x, y: point.y + offset) } ?? middleBar
        let box: CGRect = .init(old.bars[bar])
        let focus: CGFloat = zoomFocus?.y ?? (box.midY - offset)
        let part: CGFloat = min(max((focus + offset - box.minY) / box.height, 0), 1)
        let place: CGFloat = min(max(focus, 0), bounds.height)
        let limit: CGFloat = max(0, new.height - bounds.height)
        return min(max(new.bars[bar].y + new.bars[bar].height * part - place, 0), limit)
    }

    /// Draws the bars on and near the screen.
    private func drawPictures() {
        let height: CGFloat = scrollView.bounds.height
        let top: CGFloat = scrollView.contentOffset.y
        Self.withoutMotion { page.drawPictures(in: (top - height)...(top + height + height)) }
    }

    /// Shows what the drummer hears at a time.
    private func show(at time: TimeInterval) {
        guard let content: OverviewContent, let map: SongMap, !map.bars.isEmpty else {
            return
        }
        let moment: Moment = follow(time)
        let position: Double = moment.position.sixteenths
        let measures: [Measure] = content.picture.measures
        if playedBar >= measures.count || !measures[playedBar].range.contains(position) {
            playedBar = measures.lastIndex { measure in measure.start <= position } ?? 0
        }
        let measure: Measure = measures[playedBar]
        let part: CGFloat = min((position - measure.start) / (measure.end - measure.start), 1)
        let box: CGRect = .init(map.bars[playedBar])
        let end: CGFloat = scrollView.contentOffset.y + scrollView.bounds.height
        Self.withoutMotion {
            page.showPlayedPart(part, of: box)
            fadeLayer.isHidden = end + 1 >= scrollView.contentSize.height
        }
        scrollAtEdge()
        if moment.phase == .playing, time - lastTouch > Metrics.patience {
            follow(box)
        }
        drawPictures()
    }

    /// Scrolls to the bar that plays if it is not on the screen.
    private func follow(_ box: CGRect) {
        let visible: CGRect = .init(origin: scrollView.contentOffset, size: scrollView.bounds.size)
        let isVisible: Bool = box.minY >= visible.minY && box.maxY <= visible.maxY
        guard canScroll, !isVisible else {
            return
        }
        lastTouch = CACurrentMediaTime()
        let limit: CGFloat = scrollView.contentSize.height - visible.height
        let offset: CGFloat = min(max(box.minY - visible.height * Metrics.followedPlace, 0), limit)
        scrollView.setContentOffset(CGPoint(x: 0, y: offset), animated: hasMotion)
    }

    /// Scrolls on while a finger marks bars at the upper or the lower edge.
    private func scrollAtEdge() {
        guard canScroll, let finger: CGPoint = gestures?.markingFinger else {
            return
        }
        let step: CGFloat =
            finger.y < Metrics.scrollEdge
            ? -Metrics.scrollStep : finger.y > bounds.height - Metrics.scrollEdge ? Metrics.scrollStep : 0
        let limit: CGFloat = scrollView.contentSize.height - bounds.height
        let offset: CGFloat = min(max(scrollView.contentOffset.y + step, 0), limit)
        if offset != scrollView.contentOffset.y {
            scrollView.contentOffset.y = offset
            gestures?.updateMark()
        }
    }
}
