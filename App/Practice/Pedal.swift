import SwiftUI

/// A foot pedal that controls the practice screen.
struct Pedal: UIViewRepresentable {
    /// What the drummer practices.
    let model: PracticeModel
    /// Tells whether the notes are on the screen; elsewhere the keys belong to the fields for text.
    let isActive: Bool

    func makeUIView(context _: Context) -> PedalView {
        let view: PedalView = .init()
        view.handle = { [model] gesture in model.handle(gesture) }
        view.isAccessibilityElement = false
        return view
    }

    func updateUIView(_ view: PedalView, context _: Context) {
        view.isActive = isActive
    }
}
