import SwiftUI

/// A foot pedal that controls the practice screen.
struct Pedal: UIViewRepresentable {
    /// What the drummer practices.
    let model: PracticeModel

    func makeUIView(context _: Context) -> PedalView {
        let view: PedalView = .init()
        view.handle = { [model] gesture in model.handle(gesture) }
        view.isAccessibilityElement = false
        return view
    }

    func updateUIView(_: PedalView, context _: Context) {
        // The keys always do the same.
    }
}
