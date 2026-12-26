import SwiftUI

/// A few words that lead to the measurement of a wireless device that the app does not know yet.
///
/// Without the measurement the picture runs ahead of the sound, and nobody would know why.
struct SoundHint: View {
    /// The state of the app.
    let app: AppModel
    /// Opens the measurement.
    let open: () -> Void

    var body: some View {
        if app.unmatchedDevice != nil {
            Button("Match picture to sound", action: open)
                .font(.system(size: Theme.TextSize.detail, weight: .semibold))
                .underline()
                .lineLimit(1)
                .frame(minHeight: Theme.touchSize)
                .contentShape(.rect)
                .buttonStyle(.plain)
        }
    }
}
