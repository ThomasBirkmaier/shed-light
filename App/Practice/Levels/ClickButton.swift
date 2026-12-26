import SwiftUI

/// Opens the settings for the click.
struct ClickButton: View {
    /// The size of the sign in points.
    private static let symbolSize: CGFloat = 20

    /// Opens the settings, or closes them.
    let toggle: () -> Void

    var body: some View {
        Button(action: toggle) {
            Label("Click settings", systemImage: "metronome")
                .labelStyle(.iconOnly)
                .font(.system(size: Self.symbolSize, weight: .light))
                .foregroundStyle(.mutedInk)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("click")
    }
}
