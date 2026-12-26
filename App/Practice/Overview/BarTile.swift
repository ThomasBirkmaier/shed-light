import Notation
import SwiftUI

/// One bar of the overview.
///
/// Its picture is drawn once for each size. A mark only changes the ground, so it follows the finger at once.
final class BarTile {
    /// The measures of a bar in points unless a comment says otherwise.
    private enum Metrics {
        /// The space after a bar, after the last bar of a phrase, and after a very narrow bar.
        static let gap: CGFloat = 1
        static let phraseGap: CGFloat = 3
        static let narrowGap: CGFloat = 0.5
        /// The width below which a bar counts as very narrow.
        static let narrowWidth: CGFloat = 8
        /// The number of bars in a phrase.
        static let phrase: Int = 4
        /// The largest rounding, and the rounding as a share of the width.
        static let largestRadius: CGFloat = 4
        static let radiusShare: CGFloat = 0.17
        /// The share of the color of the section in the ground.
        static let restingShare: Double = 0.3
        static let markedShare: Double = 0.6
        /// The opacity of a bar while others are marked.
        static let restingOpacity: Float = 0.4
    }

    /// Holds the ground and the picture.
    let layer: CALayer = .init()

    /// The hits of the bar.
    private var thumbnail: BarThumbnail?
    /// The number of the bar in its section.
    private var number: Int = 1
    /// The ground while the bar is not marked, and while it is.
    private var grounds: (resting: CGColor, marked: CGColor)?
    /// The size of the present picture.
    private var drawnSize: CGSize = .zero

    /// Takes the content of the bar.
    ///
    /// - Parameters:
    ///   - thumbnail: The hits of the bar.
    ///   - number: The number of the bar in its section.
    ///   - color: The color of the section.
    func setContent(_ thumbnail: BarThumbnail, number: Int, color: Color) {
        self.thumbnail = thumbnail
        self.number = number
        grounds = (
            UIColor(Color.stage.mix(with: color, by: Metrics.restingShare)).cgColor,
            UIColor(Color.stage.mix(with: color, by: Metrics.markedShare)).cgColor
        )
        drawnSize = .zero
    }

    /// Takes a place on the page.
    func setPlace(_ box: Box) {
        let isLast: Bool = number.isMultiple(of: Metrics.phrase)
        let gap: CGFloat =
            box.width > Metrics.narrowWidth ? (isLast ? Metrics.phraseGap : Metrics.gap) : Metrics.narrowGap
        layer.frame = CGRect(x: box.x, y: box.y, width: max(box.width - gap, 1), height: box.height)
        layer.cornerRadius = min(Metrics.largestRadius, box.width * Metrics.radiusShare)
        layer.masksToBounds = true
    }

    /// Shows whether the bar is marked, and whether others are.
    func setMarked(_ isMarked: Bool, hasMark: Bool) {
        layer.backgroundColor = isMarked ? grounds?.marked : grounds?.resting
        layer.opacity = hasMark && !isMarked ? Metrics.restingOpacity : 1
    }

    /// Draws the picture if it is missing for the present size.
    func drawIfNeeded(scale: CGFloat) {
        let bounds: CGRect = layer.bounds
        guard drawnSize != bounds.size, let thumbnail: BarThumbnail else {
            return
        }
        drawnSize = bounds.size
        layer.contentsScale = scale
        layer.contents = MarkPainter.image(
            of: thumbnail.marks(width: bounds.width, height: bounds.height, number: number),
            in: bounds,
            scale: scale
        )
    }

    /// Gives the memory of the picture back while the bar is far from the screen.
    func dropPicture() {
        drawnSize = .zero
        layer.contents = nil
    }
}
