import PracticeCore
import SwiftUI

/// The buttons that open the menus and the overview.
struct MenuButtons: View {
    /// What the drummer practices.
    let model: PracticeModel
    /// The menu that is open, or nothing.
    @Binding var menu: PracticeMenu?

    var body: some View {
        HStack(spacing: 0) {
            WordButton(title: "Fills", isActive: menu == .places) { menu = .places }
            WordButton(title: "Click", isActive: menu == .sound) { menu = .sound }
            WordButton(title: "Overview", isActive: false) { model.openOverview() }
            Button("More settings", systemImage: "ellipsis") { menu = .more }
                .labelStyle(.iconOnly)
                .foregroundStyle(.mutedInk)
                .frame(width: Theme.touchSize, height: Theme.touchSize)
                .contentShape(.rect)
                .buttonStyle(.plain)
        }
        .opacity(model.session.isPlaying ? Theme.restingOpacity : 1)
    }
}
