import PracticeCore
import SwiftUI

/// The words for the drums and for the loop; the first one switches the drums, the second one opens the loop menu.
struct PlaybackChips: View {
    /// What the drummer practices.
    let model: PracticeModel
    /// The menu that is open, or nothing.
    @Binding var menu: PracticeMenu?

    /// The words for the state of practicing.
    private var wording: PracticeWording { PracticeWording(session: model.session) }

    var body: some View {
        WordButton(title: wording.drums, isActive: model.session.settings.drums != .always) {
            model.set(\.drums, to: model.session.settings.drums == .always ? .never : .always)
        }
        .accessibilityIdentifier("drums")
        WordButton(title: wording.automation, isActive: menu == .loop) {
            menu = .loop
        }
        .accessibilityIdentifier("loop")
    }
}
