import SwiftUI

/// The one filled button of the practice screen.
struct FilledButton: View {
    /// The height beside other controls.
    private static let wideHeight: CGFloat = 40
    /// The height in the row of the play button.
    private static let uprightHeight: CGFloat = 50
    /// The smallest width.
    private static let smallestWidth: CGFloat = 150
    /// The width of the line around a button without a ground.
    private static let lineWidth: CGFloat = 2

    /// What a tap does.
    let title: String
    /// What explains the title.
    let detail: String
    /// The color of the ground, or of the line around a button without one.
    let color: Color
    /// The color of the words.
    let wordColor: Color
    /// Tells whether the button stands beside other controls and therefore keeps its words in one line.
    let isWide: Bool
    /// Tells whether the button has only a line, because its step waits.
    var isWaiting: Bool = false
    /// What a tap does.
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            words
                .lineLimit(1)
                .foregroundStyle(wordColor)
                .padding(.horizontal, Theme.menuPadding)
                .frame(minWidth: Self.smallestWidth, maxWidth: isWide ? nil : .infinity)
                .frame(height: isWide ? Self.wideHeight : Self.uprightHeight)
                .background(isWaiting ? .clear : color, in: .capsule)
                .overlay { Capsule().strokeBorder(color, lineWidth: Self.lineWidth) }
                .frame(minHeight: Theme.touchSize)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    /// The words: beside each other or one above the other.
    private var words: some View {
        let layout: AnyLayout =
            isWide ? AnyLayout(HStackLayout(spacing: Theme.spacing)) : AnyLayout(VStackLayout(spacing: 0))
        return layout {
            Text(title)
                .font(.narrow(Theme.TextSize.button, weight: .heavy))
            Text(detail)
                .font(.narrow(Theme.TextSize.detail, weight: .semibold))
        }
    }
}
