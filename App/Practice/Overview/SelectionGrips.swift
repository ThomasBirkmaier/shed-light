import Notation
import UIKit

/// The grips at the start and at the end of the marked bars.
final class SelectionGrips {
    /// The measures of a grip in points.
    private enum Metrics {
        /// The width of the line beside the bars.
        static let lineWidth: CGFloat = 4
        /// How far the line reaches beyond the bar.
        static let overhang: CGFloat = 2
        /// The size of the round end.
        static let knobSize: CGFloat = 14
        /// The space between the line and the bar.
        static let gap: CGFloat = 2
        /// How far from the line a finger still hits the grip.
        static let reach: CGFloat = 26
        /// How far above and below the bar a finger still hits the grip.
        static let verticalReach: CGFloat = 16
        /// How far outside of the bars the middle of the hit area lies, so that the bars stay free.
        static let reachOffset: CGFloat = 8
    }

    /// An end of the marked bars.
    enum End {
        case start
        case end
    }

    /// Holds both grips.
    let layer: CALayer = .init()

    /// The line and the round end at the start.
    private let start: CAShapeLayer = .init()
    /// The line and the round end at the end.
    private let end: CAShapeLayer = .init()
    /// The first and the last marked bar, or nothing if none are marked.
    private var boxes: (first: CGRect, last: CGRect)?

    /// Creates grips that are hidden until bars are marked.
    init() {
        for grip: CAShapeLayer in [start, end] {
            grip.fillColor = UIColor(resource: .ink).cgColor
            layer.addSublayer(grip)
        }
    }

    /// Returns how far a finger is from a grip, or infinity if it is too far above or below.
    private static func distance(from point: CGPoint, to x: CGFloat, beside box: CGRect) -> CGFloat {
        let rows: ClosedRange<CGFloat> =
            (box.minY - Metrics.verticalReach)...(box.maxY + Metrics.verticalReach)
        return rows.contains(point.y) ? abs(point.x - x) : .infinity
    }

    /// Returns the outline of a grip.
    private static func grip(x: CGFloat, beside box: CGRect, hasKnobAbove: Bool) -> CGPath {
        let path: CGMutablePath = .init()
        let line: CGRect = .init(
            x: x - Metrics.lineWidth.half,
            y: box.minY - Metrics.overhang,
            width: Metrics.lineWidth,
            height: box.height + Metrics.overhang + Metrics.overhang
        )
        let middle: CGFloat = hasKnobAbove ? line.minY : line.maxY
        path.addRoundedRect(in: line, cornerWidth: line.width.half, cornerHeight: line.width.half)
        path.addEllipse(
            in: CGRect(
                x: x - Metrics.knobSize.half,
                y: middle - Metrics.knobSize.half,
                width: Metrics.knobSize,
                height: Metrics.knobSize
            )
        )
        return path
    }

    /// Shows the grips beside bars, or hides them.
    func setBars(_ first: Box?, _ last: Box?) {
        guard let first: Box, let last: Box else {
            boxes = nil
            layer.isHidden = true
            return
        }
        layer.isHidden = false
        boxes = (CGRect(first), CGRect(last))
        start.path = Self.grip(x: first.x - Metrics.gap, beside: CGRect(first), hasKnobAbove: true)
        end.path = Self.grip(x: last.x + last.width, beside: CGRect(last), hasKnobAbove: false)
    }

    /// Returns the end whose grip lies under a finger, or nothing if none does.
    func end(at point: CGPoint) -> End? {
        guard let boxes: (first: CGRect, last: CGRect) else {
            return nil
        }
        let toStart: CGFloat = Self.distance(
            from: point,
            to: boxes.first.minX - Metrics.reachOffset,
            beside: boxes.first
        )
        let toEnd: CGFloat = Self.distance(
            from: point,
            to: boxes.last.maxX + Metrics.reachOffset,
            beside: boxes.last
        )
        guard min(toStart, toEnd) <= Metrics.reach else {
            return nil
        }
        return toStart < toEnd ? .start : .end
    }
}
