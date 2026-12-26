import Notation
import QuartzCore

/// A layer for a few shapes that change from frame to frame.
nonisolated final class MarkLayer: CALayer {
    /// The shapes that the layer shows.
    private var marks: [Mark] = []
    /// The look of the screen for which they are colored.
    private var appearance: Appearance = .dark

    /// Shows other shapes, but no labels.
    func show(_ marks: [Mark], in appearance: Appearance) {
        guard marks != self.marks || appearance != self.appearance else {
            return
        }
        self.marks = marks
        self.appearance = appearance
        let shapes: [CAShapeLayer] = sublayers?.compactMap { layer in layer as? CAShapeLayer } ?? []
        for (index, mark): (Int, Mark) in marks.enumerated() {
            show(mark, in: index < shapes.count ? shapes[index] : addShape())
        }
        for shape: CAShapeLayer in shapes.dropFirst(marks.count) {
            shape.isHidden = true
        }
    }

    /// Gives a shape the form of a mark.
    private func show(_ mark: Mark, in shape: CAShapeLayer) {
        switch mark {
        case .fill(let outline, let tint):
            shape.path = MarkPainter.path(of: outline)
            shape.fillColor = CGColor.tint(tint, in: appearance)
            shape.strokeColor = nil
            shape.isHidden = false

        case .label:
            shape.isHidden = true

        case .stroke(let outline, let tint, let width):
            shape.path = MarkPainter.path(of: outline)
            shape.fillColor = nil
            shape.strokeColor = CGColor.tint(tint, in: appearance)
            shape.lineWidth = width
            shape.lineCap = .round
            shape.lineJoin = .round
            shape.isHidden = false
        }
    }

    /// Adds room for another shape.
    private func addShape() -> CAShapeLayer {
        let shape: CAShapeLayer = .init()
        addSublayer(shape)
        return shape
    }
}
