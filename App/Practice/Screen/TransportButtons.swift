import PracticeCore
import SwiftUI

/// The buttons that start the song and go to another place.
struct TransportButtons: View {
    /// The size of the large symbol.
    private static let largeSymbol: CGFloat = 30
    /// The size of the small symbols.
    private static let smallSymbol: CGFloat = 22
    /// The width of a button.
    private static let width: CGFloat = 52

    /// What the drummer practices.
    let model: PracticeModel

    var body: some View {
        HStack(spacing: 0) {
            button("Previous place", symbol: "chevron.left", size: Self.smallSymbol) { model.send(.skip(-1)) }
                .foregroundStyle(.mutedInk)
            button(
                model.session.isPlaying ? "Stop" : "Play",
                symbol: model.session.isPlaying ? "stop.fill" : "play.fill",
                size: Self.largeSymbol
            ) {
                model.send(.togglePlayback)
            }
            .accessibilityIdentifier("play")
            button("Next place", symbol: "chevron.right", size: Self.smallSymbol) { model.send(.skip(1)) }
                .foregroundStyle(.mutedInk)
        }
    }

    /// A button with a symbol.
    private func button(
        _ title: String,
        symbol: String,
        size: CGFloat,
        action: @escaping () -> Void
    ) -> some View {
        Button(title, systemImage: symbol, action: action)
            .labelStyle(.iconOnly)
            .font(.system(size: size, weight: .medium))
            .frame(width: Self.width, height: Self.width)
            .contentShape(.rect)
            .buttonStyle(.plain)
    }
}
