import SwiftUI

/// The line of the song on the practice screen.
struct SongLine: UIViewRepresentable {
    /// What the drummer practices.
    let model: PracticeModel

    func makeUIView(context _: Context) -> SongLineView {
        let view: SongLineView = .init()
        view.follow = { [model] in model.lineScene }
        view.handle = { [model] gesture in model.handle(gesture) }
        view.released = { [model] in model.island.setOpen(false) }
        view.isAccessibilityElement = true
        view.accessibilityIdentifier = "songLine"
        view.accessibilityLabel = "Song"
        view.accessibilityHint = "Tap a section to loop it, or swipe up or down to go to another one"
        view.accessibilityTraits = .adjustable
        return view
    }

    func updateUIView(_ view: SongLineView, context: Context) {
        let wording: PracticeWording = .init(session: model.shown)
        view.hasMotion = !context.environment.accessibilityReduceMotion
        view.content = model.line
        view.accessibilityValue = "\(wording.target), \(wording.place)"
    }
}
