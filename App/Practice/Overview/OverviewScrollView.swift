import UIKit

/// Scrolls the overview, but leaves the movements that mark bars to the overview.
final class OverviewScrollView: UIScrollView {
    /// Tells whether a movement scrolls; the place is where the finger came down.
    var mayScroll: (_ start: CGPoint, _ movement: CGPoint) -> Bool = { _, _ in true }

    override func gestureRecognizerShouldBegin(_ recognizer: UIGestureRecognizer) -> Bool {
        guard recognizer === panGestureRecognizer, recognizer.numberOfTouches == 1 else {
            return super.gestureRecognizerShouldBegin(recognizer)
        }
        let movement: CGPoint = panGestureRecognizer.translation(in: self)
        let place: CGPoint = recognizer.location(in: self)
        let start: CGPoint = .init(x: place.x - movement.x, y: place.y - movement.y)
        return mayScroll(start, movement) && super.gestureRecognizerShouldBegin(recognizer)
    }
}
