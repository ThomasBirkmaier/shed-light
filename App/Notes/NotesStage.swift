import SwiftUI

/// The notes of the song on the practice screen.
struct NotesStage: UIViewRepresentable {
    /// What the drummer practices.
    let model: PracticeModel

    func makeUIView(context _: Context) -> NotesView {
        let view: NotesView = .init()
        view.follow = { [model] time in model.follow(at: time) }
        view.showed = { [model] camera, time, interval, isSounding in
            model.showed(through: camera, at: time, after: interval, isSounding: isSounding)
        }
        view.handle = { [model] gesture in model.handle(gesture) }
        view.openingZoom = model.zoom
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
        view.accessibilityValue = PracticeWording(session: model.session).place
    }
}
