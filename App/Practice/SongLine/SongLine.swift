import SwiftUI

/// The line of the song on the practice screen.
struct SongLine: UIViewRepresentable {
    /// What the drummer practices.
    let model: PracticeModel
    /// The empty room at the lower edge in points, which is there if the line ends at the edge of the display.
    let foot: CGFloat

    func makeUIView(context _: Context) -> SongLineView {
        let view: SongLineView = .init(foot: foot)
        view.follow = { [model] in model.lineScene }
        view.handle = { [model] gesture in model.handle(gesture) }
        view.touched = { [model] isTouched in model.setTouched(.songLine, isTouched) }
        view.released = { [model] in model.island.setOpen(false) }
        view.isAccessibilityElement = true
        view.accessibilityIdentifier = "songLine"
        view.accessibilityLabel = "Song overview"
        view.accessibilityHint = "Swipe up or down to go to another section. Double-tap to loop a section."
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
