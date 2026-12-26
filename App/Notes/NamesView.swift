import UIKit

/// The names of the drums to the left of the notes.
final class NamesView: UIView {
    /// The size of the names in points.
    private var size: CGSize = .zero

    /// Creates an empty view.
    init() {
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        layer.contentsGravity = .resize
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        nil
    }

    /// Shows the names of the drums of a song.
    func show(_ canvas: RowCanvas) {
        size = CGSize(width: canvas.namesWidth, height: canvas.bounds.height)
        layer.contents = canvas.names
    }

    /// Stands at the left edge of the stage.
    ///
    /// - Parameter top: The upper edge of the notes.
    func place(below top: CGFloat) {
        frame = CGRect(origin: CGPoint(x: 0, y: top), size: size)
    }
}
