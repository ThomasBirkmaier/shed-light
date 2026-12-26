import SwiftUI

/// The look of a symbol that steps back while a tap would do nothing.
struct OverviewButtonStyle: ButtonStyle {
    /// Tells whether a tap does something.
    @Environment(\.isEnabled)
    private var isEnabled: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(.ink)
            .opacity(isEnabled && !configuration.isPressed ? 1 : Theme.restingOpacity)
    }
}
