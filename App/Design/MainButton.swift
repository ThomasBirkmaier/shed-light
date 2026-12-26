import SwiftUI

/// The one filled button of a screen, which leads on.
struct MainButton: View {
    /// The height of the button.
    private static let height: CGFloat = 50

    /// The words on the button.
    let title: String
    /// What a tap does.
    let action: () -> Void

    /// Tells whether a tap does something.
    @Environment(\.isEnabled)
    private var isEnabled: Bool

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: Theme.TextSize.button, weight: .semibold))
                .foregroundStyle(.inkOnHighlight)
                .frame(maxWidth: .infinity)
                .frame(height: Self.height)
                .background(.highlight, in: .capsule)
                .opacity(isEnabled ? 1 : Theme.restingOpacity)
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
    }
}
