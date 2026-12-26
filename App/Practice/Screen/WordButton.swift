import SwiftUI

/// A button that is only a word, with a large invisible area around it.
struct WordButton: View {
    /// The word.
    let title: String
    /// Tells whether the word stands out.
    let isActive: Bool
    /// What a tap does.
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.narrow(Theme.TextSize.detail, weight: isActive ? .heavy : .semibold))
                .foregroundStyle(isActive ? .ink : .mutedInk)
                .lineLimit(1)
                .padding(.horizontal, Theme.spacing)
                .frame(minWidth: Theme.touchSize, minHeight: Theme.touchSize)
                .fixedSize()
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}
