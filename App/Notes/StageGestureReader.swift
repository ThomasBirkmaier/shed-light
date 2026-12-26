import PracticeCore
import UIKit

/// Turns touches on the stage into what the drummer wants.
///
/// The whole stage is the control, so a drummer hits it with a stick in the hand and without a look.
final class StageGestureReader: NSObject {
    /// The measures of the gestures, in points unless a comment says otherwise.
    private enum Metrics {
        /// How long a finger rests before it marks bars, in seconds.
        static let holdTime: TimeInterval = 0.42
        /// How far a finger may move while it rests.
        static let holdLooseness: CGFloat = 12
        /// How far a finger moves to the side to reach another place.
        static let skipDistance: CGFloat = 40
        /// How far a finger moves up or down for one step of the tempo.
        static let tempoDistance: CGFloat = 24
        /// How much two fingers move together to show the whole song.
        static let zoomOutScale: CGFloat = 0.78
    }

    /// The direction in which a finger moves.
    private enum Axis {
        case horizontal
        case vertical
    }

    /// Takes what the drummer wants.
    var send: (StageGesture) -> Void = { _ in
        // Set by the screen that shows the stage.
    }

    /// The stage that is touched.
    private weak var stage: NotesView?
    /// The direction of the present movement.
    private var axis: Axis?
    /// The number of tempo steps that the present movement has made.
    private var tempoSteps: Int = 0
    /// The place where the drummer started to mark bars.
    private var markStart: Position?
    /// Lets the drummer feel each step.
    private let feedback: UISelectionFeedbackGenerator

    /// Listens to the touches on a stage.
    init(stage: NotesView) {
        self.stage = stage
        feedback = UISelectionFeedbackGenerator(view: stage)
        super.init()
        let hold: UILongPressGestureRecognizer = .init(target: self, action: #selector(hold))
        hold.minimumPressDuration = Metrics.holdTime
        hold.allowableMovement = Metrics.holdLooseness
        let pan: UIPanGestureRecognizer = .init(target: self, action: #selector(pan))
        pan.maximumNumberOfTouches = 1
        let recognizers: [UIGestureRecognizer] = [
            UITapGestureRecognizer(target: self, action: #selector(tap)),
            UIPinchGestureRecognizer(target: self, action: #selector(pinch)),
            hold,
            pan
        ]
        for recognizer: UIGestureRecognizer in recognizers {
            stage.addGestureRecognizer(recognizer)
        }
    }

    @objc
    private func tap() {
        send(.toggle)
    }

    @objc
    private func pan(_ recognizer: UIPanGestureRecognizer) {
        let distance: CGPoint = recognizer.translation(in: stage)
        switch recognizer.state {
        case .began:
            axis = abs(distance.x) > abs(distance.y) ? .horizontal : .vertical
            tempoSteps = 0

        case .changed where axis == .vertical:
            let steps: Int = .init((-distance.y / Metrics.tempoDistance).rounded())
            if steps != tempoSteps {
                feedback.selectionChanged()
                send(.stepTempo(steps - tempoSteps))
                tempoSteps = steps
            }

        case .ended where axis == .horizontal && abs(distance.x) > Metrics.skipDistance:
            send(.skip(distance.x < 0 ? 1 : -1))

        default:
            break
        }
    }

    @objc
    private func hold(_ recognizer: UILongPressGestureRecognizer) {
        let place: Position? = stage?.position(at: recognizer.location(in: stage))
        switch recognizer.state {
        case .began:
            markStart = place
            feedback.selectionChanged()
            if let place: Position {
                send(.mark(from: place, upTo: place))
            }

        case .changed:
            if let markStart: Position, let place: Position {
                send(.mark(from: markStart, upTo: place))
            }

        case .ended:
            if let markStart: Position, let place: Position {
                send(.loop(from: markStart, upTo: place))
            }

        default:
            send(.cancelMark)
        }
    }

    @objc
    private func pinch(_ recognizer: UIPinchGestureRecognizer) {
        guard recognizer.state == .changed, recognizer.scale < Metrics.zoomOutScale else {
            return
        }
        // Ends the gesture, so that it opens the overview only once.
        recognizer.state = .ended
        send(.zoomOut)
    }
}
