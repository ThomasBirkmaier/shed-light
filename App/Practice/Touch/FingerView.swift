import UIKit

/// A view that hands its touches on to a surface.
class FingerView: UIView {
    /// Takes what the drummer wants; the places in it count from the upper left corner of the window.
    var handle: (StageGesture) -> Void = { _ in
        // Set by the screen that shows the view.
    }

    /// Hears whether a finger lies on the view.
    var touched: (Bool) -> Void = { _ in
        // Set by the screen that shows the view.
    }

    /// Hears that a finger left the view.
    var released: () -> Void = {
        // Set by the screen that shows the view.
    }

    /// Turns the touches into what the drummer wants.
    private let fingers: any FingerSurface
    /// The touches of the fingers that lie on the view.
    ///
    /// An event can also name touches that the view never gets, because the way back to the library took them.
    private var resting: Set<UITouch> = [] {
        didSet { touched(!resting.isEmpty) }
    }
    /// Lets the drummer feel each bar that a finger marks.
    private lazy var feedback: UISelectionFeedbackGenerator = .init(view: self)

    /// Creates a view for a surface.
    init(fingers: any FingerSurface) {
        self.fingers = fingers
        super.init(frame: .zero)
        clipsToBounds = true
        isMultipleTouchEnabled = true
        fingers.tick = { [weak self] in self?.feedback.selectionChanged() }
        fingers.send = { [weak self] gesture in
            guard let self else {
                return
            }
            handle(gesture.moved { point in convert(point, to: nil) })
        }
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        nil
    }

    /// Tells the surface where the edges of the screen are.
    func updateScreen() {
        let screen: CGRect = convert(window?.bounds ?? .zero, from: nil)
        fingers.screen = screen.minX...screen.maxX
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        guard window == nil else {
            return
        }
        // No frame comes any more. So a picture that still rolls would never let the song go on.
        fingers.cancel()
        if !resting.isEmpty {
            resting = []
        }
    }

    override func touchesBegan(_ touches: Set<UITouch>, with _: UIEvent?) {
        updateScreen()
        resting.formUnion(touches)
        for touch: UITouch in touches {
            fingers.begin(touch.hash, at: touch.location(in: self), time: touch.timestamp)
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with _: UIEvent?) {
        for touch: UITouch in touches {
            fingers.move(touch.hash, to: touch.location(in: self), time: touch.timestamp)
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with _: UIEvent?) {
        for touch: UITouch in touches {
            fingers.end(touch.hash, time: touch.timestamp)
        }
        resting.subtract(touches)
        released()
    }

    override func touchesCancelled(_: Set<UITouch>, with _: UIEvent?) {
        fingers.cancel()
        resting = []
    }
}
