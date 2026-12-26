import PracticeCore
import SwiftUI

/// The notes of the song on the practice screen.
struct NotesStage: UIViewRepresentable {
    /// What the drummer practices.
    let model: PracticeModel

    func makeUIView(context _: Context) -> NotesView {
        let view: NotesView = .init()
        view.follow = { [model] time in model.follow(at: time) }
        view.count = { [model] time, interval, isPlaying in
            model.count(time: time, interval: interval, isPlaying: isPlaying)
        }
        view.gestures?.send = { [model] gesture in model.handle(gesture) }
        view.pressed = { [model] gesture in model.handle(gesture) }
        view.isAccessibilityElement = true
        view.accessibilityIdentifier = "stage"
        view.accessibilityLabel = "Notes"
        view.accessibilityHint = "Starts or stops the song"
        view.accessibilityTraits = [.startsMediaSession, .button]
        return view
    }

    func updateUIView(_ view: NotesView, context: Context) {
        view.hasMotion = !context.environment.accessibilityReduceMotion
        view.content = model.notes
        view.select(model.markedBars)
        view.accessibilityValue = PracticeWording(session: model.session).stagePlace
    }
}
