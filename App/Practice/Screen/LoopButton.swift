import SwiftUI

/// The words for what happens after a round; a tap opens the menu for the loop.
struct LoopButton: View {
    /// What the drummer practices.
    let model: PracticeModel
    /// The menu that is open, or nothing.
    @Binding var menu: PracticeMenu?

    var body: some View {
        WordButton(title: PracticeWording(session: model.session).automation, isActive: menu == .loop) {
            menu = .loop
        }
        .accessibilityIdentifier("loop")
    }
}
