import SwiftUI

/// Offers the measurement of how late the sound arrives, once for each wireless device.
struct SoundHint: View {
    /// The state of the app.
    let app: AppModel
    /// Opens the measurement.
    let matchSound: () -> Void

    var body: some View {
        if let device: OutputDevice = app.unmatchedDevice {
            HStack(spacing: Theme.smallSpacing) {
                Text("\(device.name) can play later than the picture shows.")
                    .font(.system(size: Theme.TextSize.note))
                    .foregroundStyle(.mutedInk)
                    .lineLimit(1 + 1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                WordButton(title: "Sync", isActive: true, action: matchSound)
                WordButton(title: "Not now", isActive: false) { app.setExtraDelay(0) }
            }
            .padding(.leading, Theme.margin)
            .background(.panel, in: .rect(cornerRadius: Theme.choiceRadius))
            .accessibilityIdentifier("sound-hint")
        }
    }
}
