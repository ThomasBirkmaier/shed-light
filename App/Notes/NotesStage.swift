import PracticeCore
import SwiftUI

/// The notes of the song on the practice screen.
struct NotesStage: UIViewRepresentable {
    /// What the drummer practices.
    let model: PracticeModel

    func makeUIView(context _: Context) -> NotesView {
        let view: NotesView = .init()
        view.follow = { [model] time in model.follow(at: time) }
        view.showed = { [model] frame in
            model.showed(frame)
        }
        view.handle = { [model] gesture in model.handle(gesture) }
        view.touched = { [model] isTouched in model.setTouched(.notes, isTouched) }
        view.released = { [model] in model.island.setOpen(false) }
        view.isAccessibilityElement = true
        view.accessibilityIdentifier = "stage"
        view.accessibilityLabel = "Notes"
        view.accessibilityTraits = [.startsMediaSession, .button]
        return view
    }

    func updateUIView(_ view: NotesView, context: Context) {
        view.hasMotion = !context.environment.accessibilityReduceMotion
        // Another picture of the song keeps the size of the notes.
        view.openingZoom = model.zoom
        view.content = model.notes
        view.accessibilityHint =
            model.session.isPlaying
            ? "Stops the song" : "Starts the song. Do it twice quickly to start from the beginning."
        view.accessibilityValue = PracticeWording(session: model.session).playback
    }
}
