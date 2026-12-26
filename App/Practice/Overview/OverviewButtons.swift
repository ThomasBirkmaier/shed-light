import SwiftUI

/// The buttons at the top of the overview: smaller and larger bars, and the way back to the notes.
struct OverviewButtons: View {
    /// What the drummer practices.
    let model: PracticeModel
    /// The state of the overview.
    let overview: OverviewModel

    var body: some View {
        HStack(spacing: 0) {
            button("Smaller bars", symbol: "minus.magnifyingglass") { overview.zoom(by: -1) }
                .disabled(!overview.canZoomOut)
            button("Larger bars", symbol: "plus.magnifyingglass") { overview.zoom(by: 1) }
                .disabled(!overview.canZoomIn)
            WordButton(title: "Notes", isActive: true) { model.overview = nil }
        }
    }

    /// A button with a symbol.
    private func button(_ title: String, symbol: String, action: @escaping () -> Void) -> some View {
        Button(title, systemImage: symbol, action: action)
            .labelStyle(.iconOnly)
            .font(.system(size: Theme.TextSize.button))
            .frame(width: Theme.touchSize, height: Theme.touchSize)
            .contentShape(.rect)
            .buttonStyle(OverviewButtonStyle())
    }
}
