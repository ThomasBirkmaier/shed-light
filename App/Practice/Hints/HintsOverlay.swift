import SwiftUI

/// Shows the gestures over the first song that the drummer opens, until a tap takes them away.
struct HintsOverlay: View {
    /// How much of the notes the ground covers.
    private static let groundOpacity: Double = 0.93

    /// Takes the gestures away.
    let close: () -> Void

    var body: some View {
        GeometryReader { screen in
            ScrollView {
                Button(action: close) {
                    VStack(alignment: .leading, spacing: Theme.margin) {
                        Text("One hand is enough")
                            .font(.system(size: Theme.TextSize.page, weight: .semibold))
                        GestureHints()
                        HairlineView()
                        Text("Tap to begin")
                            .font(.system(size: Theme.TextSize.body))
                            .foregroundStyle(.mutedInk)
                    }
                    .multilineTextAlignment(.leading)
                    .padding(.horizontal, Theme.screenMargin)
                    .padding(.vertical, Theme.margin)
                    .frame(maxWidth: .infinity, minHeight: screen.size.height)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("hints")
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .foregroundStyle(.ink)
        .background {
            Rectangle()
                .fill(.ultraThinMaterial)
                .overlay(.stage.opacity(Self.groundOpacity))
                .ignoresSafeArea()
        }
        .accessibilityAddTraits(.isModal)
    }
}
