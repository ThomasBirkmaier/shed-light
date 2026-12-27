import SwiftUI
import UIKit

/// An invisible view that hears a finger at the left edge of the screen.
///
/// The recognizer stands on the view around all pages, because what comes down at the edge belongs to the notes or to a
/// control as long as it does not move to the right.
final class EdgeFingerView: UIView, UIGestureRecognizerDelegate {
    /// How the notes go on after the finger left them.
    var motion: () -> Animation? = { nil }

    /// The state of the app.
    private let app: AppModel
    /// Hears the finger.
    private let recognizer: UIPanGestureRecognizer = .init()

    /// Creates a view that pulls the notes of an app aside.
    init(app: AppModel) {
        self.app = app
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        recognizer.addTarget(self, action: #selector(pull))
        recognizer.maximumNumberOfTouches = 1
        // What moves to the right must not also move the notes or the song.
        recognizer.delaysTouchesBegan = true
        recognizer.delegate = self
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        nil
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        recognizer.view?.removeGestureRecognizer(recognizer)
        window?.rootViewController?.view.addGestureRecognizer(recognizer)
    }

    override func gestureRecognizerShouldBegin(_: UIGestureRecognizer) -> Bool {
        let way: CGPoint = recognizer.translation(in: recognizer.view)
        return way.x > abs(way.y)
    }

    func gestureRecognizer(_: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        guard let page: UIView = recognizer.view else {
            return false
        }
        return app.canPullNotes(from: touch.location(in: page), in: page.bounds.size)
    }

    func gestureRecognizer(
        _: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith _: UIGestureRecognizer
    ) -> Bool {
        // A control below the finger follows it from the start and would keep it to itself.
        true
    }

    /// Follows the finger.
    @objc
    private func pull() {
        switch recognizer.state {
        case .began, .changed:
            app.pullNotes(to: recognizer.translation(in: recognizer.view).x)

        case .ended:
            release(at: recognizer.velocity(in: recognizer.view).x)

        case .cancelled, .failed:
            release(at: 0)

        default:
            break
        }
    }

    /// Lets go of the notes.
    private func release(at speed: CGFloat) {
        let goesAside: Bool = app.slide.goesAside(at: speed, width: recognizer.view?.bounds.width ?? 0)
        withAnimation(motion()) { app.releaseNotes(goesAside: goesAside) }
        // A control below the finger hears a little later that it is gone, and must not take it for a tap.
        Task { app.freeControls() }
    }
}
