import Notation
import UIKit

/// Turns touches on the overview into what the drummer wants.
///
/// One finger marks bars, like text. Two fingers change the size of the bars.
final class OverviewGestureReader: NSObject, UIGestureRecognizerDelegate {
    /// The measures of the gestures in points unless a comment says otherwise.
    private enum Metrics {
        /// How long a finger rests before it marks, in seconds.
        static let holdTime: TimeInterval = 0.38
        /// How much closer a level must be before the bars change their size, as a difference of logarithms.
        static let zoomInertia: CGFloat = 0.06
        /// How far left of the bars a touch counts for the names.
        static let nameEdge: CGFloat = 6
    }

    /// A mark that a finger is setting.
    private struct Mark {
        /// The bar at the end that stays.
        let anchor: Int
        /// The distance of the finger from the middle of the bar that it moves.
        let offset: CGPoint
        /// Tells whether the finger moves an end of the bars that were marked before.
        let movesEnd: Bool
        /// The bars that were marked before.
        let old: ClosedRange<Int>?
        /// The bar at the end that moves, or nothing before the drummer felt it.
        var moved: Int?
    }

    /// The overview that is touched.
    private weak var overview: OverviewView?
    /// Marks bars while a finger moves.
    private let drag: UIPanGestureRecognizer = .init()
    /// The mark that a finger is setting, or nothing.
    private var mark: Mark?
    /// The place of the finger that marks, on the screen, or nothing.
    private(set) var markingFinger: CGPoint?
    /// The width of a bar when two fingers came down.
    private var pinchedWidth: CGFloat = 0
    /// Lets the drummer feel each bar.
    private let feedback: UISelectionFeedbackGenerator

    /// Listens to the touches on an overview.
    init(overview: OverviewView) {
        self.overview = overview
        feedback = UISelectionFeedbackGenerator(view: overview)
        super.init()
        let hold: UILongPressGestureRecognizer = .init(target: self, action: #selector(hold))
        hold.minimumPressDuration = Metrics.holdTime
        drag.addTarget(self, action: #selector(drag(_:)))
        drag.maximumNumberOfTouches = 1
        drag.delegate = self
        let recognizers: [UIGestureRecognizer] = [
            UITapGestureRecognizer(target: self, action: #selector(tap)),
            UIPinchGestureRecognizer(target: self, action: #selector(pinch)),
            hold,
            drag
        ]
        for recognizer: UIGestureRecognizer in recognizers {
            overview.scrollView.addGestureRecognizer(recognizer)
        }
        overview.scrollView.mayScroll = { [weak self] start, movement in
            self?.scrolls(from: start, by: movement) ?? true
        }
    }

    func gestureRecognizerShouldBegin(_ recognizer: UIGestureRecognizer) -> Bool {
        guard recognizer === drag, let overview: OverviewView else {
            return true
        }
        let movement: CGPoint = drag.translation(in: overview.scrollView)
        let place: CGPoint = drag.location(in: overview.scrollView)
        return !scrolls(from: CGPoint(x: place.x - movement.x, y: place.y - movement.y), by: movement)
    }

    /// Tells whether a movement scrolls instead of marking bars.
    private func scrolls(from start: CGPoint, by movement: CGPoint) -> Bool {
        guard let overview: OverviewView, overview.canScroll,
            overview.page.grips.end(at: start) == nil
        else {
            return false
        }
        return abs(movement.y) > abs(movement.x) || isName(start)
    }

    /// Tells whether a place belongs to the names.
    private func isName(_ point: CGPoint) -> Bool {
        point.x < CGFloat(overview?.map?.margin ?? 0) - Metrics.nameEdge
    }

    @objc
    private func tap(_ recognizer: UITapGestureRecognizer) {
        guard let overview: OverviewView, let map: SongMap = overview.map else {
            return
        }
        overview.lastTouch = CACurrentMediaTime()
        let place: CGPoint = recognizer.location(in: overview.scrollView)
        let bar: Int = overview.bar(at: place)
        let line: SongMap.Line? = isName(place) ? map.lines.first { line in line.bars.contains(bar) } : nil
        if let line: SongMap.Line {
            overview.send(.markSection(line.section))
        } else {
            overview.send(.goTo(bar: bar))
        }
    }

    @objc
    private func hold(_ recognizer: UILongPressGestureRecognizer) {
        guard let overview: OverviewView else {
            return
        }
        let place: CGPoint = recognizer.location(in: overview.scrollView)
        if recognizer.state == .began {
            start(at: place)
        }
        follow(recognizer)
    }

    @objc
    private func drag(_ recognizer: UIPanGestureRecognizer) {
        guard let overview: OverviewView else {
            return
        }
        if recognizer.state == .began {
            let place: CGPoint = recognizer.location(in: overview.scrollView)
            let movement: CGPoint = recognizer.translation(in: overview.scrollView)
            start(at: CGPoint(x: place.x - movement.x, y: place.y - movement.y))
        }
        follow(recognizer)
    }

    @objc
    private func pinch(_ recognizer: UIPinchGestureRecognizer) {
        guard let overview: OverviewView, let map: SongMap = overview.map else {
            return
        }
        overview.lastTouch = CACurrentMediaTime()
        let width: CGFloat = map.bars.first?.width ?? 1
        if recognizer.state == .began {
            pinchedWidth = width
        }
        guard recognizer.state == .began || recognizer.state == .changed else {
            return
        }
        let lineWidth: CGFloat = width * CGFloat(map.barsPerLine)
        let wanted: CGFloat = pinchedWidth * recognizer.scale
        let distance: (Int) -> CGFloat = { count in abs(log(lineWidth / CGFloat(count) / wanted)) }
        let present: CGFloat = distance(map.barsPerLine)
        let nearest: Int? = map.levels.min { first, second in distance(first) < distance(second) }
        if let nearest: Int, nearest != map.barsPerLine, distance(nearest) < present - Metrics.zoomInertia {
            overview.zoomFocus = recognizer.location(in: overview)
            overview.send(.zoom(barsPerLine: nearest))
        }
    }

    /// Starts to mark, or to move the end whose grip lies under the finger.
    private func start(at place: CGPoint) {
        guard let overview: OverviewView, let map: SongMap = overview.map else {
            return
        }
        let old: ClosedRange<Int>? = overview.content?.selection
        let end: SelectionGrips.End? = overview.page.grips.end(at: place)
        if let old: ClosedRange<Int>, let end: SelectionGrips.End {
            let moved: CGRect = .init(map.bars[end == .start ? old.lowerBound : old.upperBound])
            mark = Mark(
                anchor: end == .start ? old.upperBound : old.lowerBound,
                offset: CGPoint(x: place.x - moved.midX, y: place.y - moved.midY),
                movesEnd: true,
                old: old,
                moved: end == .start ? old.lowerBound : old.upperBound
            )
        } else {
            mark = Mark(anchor: overview.bar(at: place), offset: .zero, movesEnd: false, old: old)
        }
        feedback.prepare()
    }

    /// Follows the finger that marks.
    private func follow(_ recognizer: UIGestureRecognizer) {
        guard let overview: OverviewView else {
            return
        }
        overview.lastTouch = CACurrentMediaTime()
        switch recognizer.state {
        case .began, .changed:
            markingFinger = recognizer.location(in: overview)
            updateMark()

        case .cancelled, .failed:
            if let old: ClosedRange<Int> = mark?.old {
                overview.send(.mark(old, movesEnd: true))
            }
            markingFinger = nil
            mark = nil

        default:
            markingFinger = nil
            mark = nil
        }
    }

    /// Marks the bars up to the one under the finger.
    func updateMark() {
        guard let overview: OverviewView, let mark: Mark, let finger: CGPoint = markingFinger else {
            return
        }
        let place: CGPoint = overview.scrollView.convert(finger, from: overview)
        let bar: Int = overview.bar(at: CGPoint(x: place.x - mark.offset.x, y: place.y - mark.offset.y))
        if bar != mark.moved {
            self.mark?.moved = bar
            feedback.selectionChanged()
        }
        overview.send(.mark(from: mark.anchor, to: bar, movesEnd: mark.movesEnd))
    }
}
