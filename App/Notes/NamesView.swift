import UIKit

/// The names of the drums to the left of the notes.
final class NamesView: UIView {
    /// The size of the names in points.
    private var size: CGSize = .zero

    /// Creates an empty view.
    init() {
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        backgroundColor = UIColor(resource: .stage)
        layer.contentsGravity = .resize
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        nil
    }

    /// Shows the names of a row.
    func show(_ canvas: RowCanvas) {
        size = CGSize(width: canvas.namesWidth, height: canvas.bounds.height)
        layer.contents = canvas.ground
        layer.contentsRect = CGRect(x: 0, y: 0, width: size.width / canvas.bounds.width, height: 1)
    }

    /// Stands in the middle of the left edge of the stage.
    func place(in stage: CGRect) {
        frame = CGRect(x: 0, y: (stage.height - size.height).half, width: size.width, height: size.height)
    }
}
