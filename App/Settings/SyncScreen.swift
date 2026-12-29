import QuartzCore
import SwiftUI

/// The measurement of how late the sound arrives, and its correction by hand.
struct SyncScreen: View {
    /// The measures of the screen in points unless a comment says otherwise.
    private enum Metrics {
        /// The four blocks, which light up with the click.
        static let blockHeight: CGFloat = 72
        static let blockRadius: CGFloat = 4
        /// The rounding of the area for the taps.
        static let areaRadius: CGFloat = 14
        /// The number of milliseconds in a second.
        static let milliseconds: Double = 1_000
    }

    /// The state of the app.
    let app: AppModel

    /// The measurement, or nothing without sound.
    @State private var sync: SyncModel?

    var body: some View {
        PlainPage(title: "Match picture to sound") {
            if let sync: SyncModel {
                device
                area(for: sync)
                correction(of: sync)
            }
        }
        .onAppear { sync = app.makeSync() }
        .onDisappear { sync?.stop() }
    }

    /// The device that the measurement is for.
    private var device: some View {
        SettingRow(
            name: "Sound output",
            info: """
                Through Bluetooth, sound arrives later than the iPhone knows. Your taps show the app how much \
                later, and it shows the notes later too. If a block still lights up before its click, pull the \
                bar to the right. The app remembers the value for each device.
                """
        ) {
            Text(app.studio?.device?.name ?? "None")
                .textSize(Theme.TextSize.choice)
                .foregroundStyle(.mutedInk)
                .lineLimit(1)
        }
    }

    /// Returns the words below the blocks.
    private func hint(for sync: SyncModel) -> String {
        guard sync.isRunning else {
            return "Tap here, then \(SyncModel.neededTaps) times along with the click"
        }
        let missing: Int = SyncModel.neededTaps - sync.tapCount
        return missing > 0 ? "\(missing) more" : "Done. Do the blocks match the click?"
    }

    /// The area for the taps with the four blocks.
    private func area(for sync: SyncModel) -> some View {
        VStack(spacing: Theme.margin) {
            TimelineView(.animation(paused: !sync.isRunning)) { context in
                let time: TimeInterval = CACurrentMediaTime() + context.date.timeIntervalSinceNow
                let beat: Int? = sync.beat(at: time)
                HStack(spacing: Theme.spacing) {
                    ForEach(0..<SyncModel.beatsPerBar, id: \.self) { index in
                        RoundedRectangle(cornerRadius: Metrics.blockRadius)
                            .fill(index == beat ? .ink : .control)
                            .frame(height: Metrics.blockHeight)
                    }
                }
            }
            Text(hint(for: sync))
                .textSize(Theme.TextSize.detail)
        }
        .padding(Theme.margin)
        .overlay {
            RoundedRectangle(cornerRadius: Metrics.areaRadius)
                .strokeBorder(.hairline)
        }
        .overlay {
            TouchDownArea { time in sync.tap(at: time) }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("tap-along")
        .accessibilityAction { sync.tap(at: CACurrentMediaTime()) }
        .padding(.vertical, Theme.margin)
    }

    /// The bar that corrects the delay.
    private func correction(of sync: SyncModel) -> some View {
        let length: TimeInterval = SyncModel.range.upperBound - SyncModel.range.lowerBound
        let nothing: Double = -SyncModel.range.lowerBound / length
        return VStack(alignment: .leading, spacing: 0) {
            ValueControl(
                name: "Show the notes later by",
                share: (sync.delay - SyncModel.range.lowerBound) / length,
                notch: nothing,
                text: "\(Int((sync.delay * Metrics.milliseconds).rounded())) ms",
                step: SyncModel.step / length,
                change: { share in sync.pull(to: SyncModel.range.lowerBound + share * length) },
                finish: {
                    // Every step counts at once.
                },
                origin: nothing
            )
            .accessibilityIdentifier("delay")
            // Whoever hears no delay says so here, and the app no longer offers the measurement.
            if sync.delay != 0 || app.unmatchedDevice != nil {
                Button(sync.delay == 0 ? "No delay" : "Reset") { sync.set(0) }
                    .textSize(Theme.TextSize.choice)
                    .foregroundStyle(.mutedInk)
                    .frame(minHeight: Theme.touchSize)
                    .contentShape(.rect)
                    .buttonStyle(.plain)
            }
        }
    }
}
