import QuartzCore
import SwiftUI

/// The measurement of how late the sound arrives, and its correction by hand.
struct SyncScreen: View {
    /// The measures of the screen in points unless a comment says otherwise.
    private enum Metrics {
        static let largestWidth: CGFloat = 520
        /// The four blocks, which light up with the click.
        static let blockHeight: CGFloat = 64
        static let blockRadius: CGFloat = 4
        /// The rounding of the area for the taps.
        static let areaRadius: CGFloat = 14
        /// The size and the width of the number.
        static let numberSize: CGFloat = 28
        static let numberWidth: CGFloat = 120
        /// The number of milliseconds in a second.
        static let milliseconds: Double = 1_000
    }

    /// The state of the app.
    let app: AppModel

    /// The measurement, or nothing without sound.
    @State private var sync: SyncModel?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.margin) {
                if let sync: SyncModel {
                    Text(
                        """
                        Tap along with the click eight times. After that, the blocks light up exactly \
                        when you hear the click.
                        """
                    )
                    area(for: sync)
                    correction(of: sync)
                    Text(
                        """
                        If a block lights up too early, tap plus. If it is too late, tap minus. \
                        The app remembers the setting for each audio device.
                        """
                    )
                    .font(.system(size: Theme.TextSize.choice))
                    .foregroundStyle(.mutedInk)
                }
            }
            .font(.system(size: Theme.TextSize.body))
            .frame(maxWidth: Metrics.largestWidth)
            .padding(.horizontal, Theme.screenMargin)
            .frame(maxWidth: .infinity)
        }
        .background(.stage)
        .foregroundStyle(.ink)
        .navigationTitle("Match picture to sound")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { sync = app.makeSync() }
        .onDisappear { sync?.stop() }
    }

    /// Returns the words below the blocks.
    private func hint(for sync: SyncModel) -> String {
        guard sync.isRunning else {
            return "Tap to start"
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
                .font(.system(size: Theme.TextSize.button, weight: .semibold))
        }
        .padding(Theme.margin)
        .background {
            RoundedRectangle(cornerRadius: Metrics.areaRadius)
                .fill(.panel)
                .stroke(.hairline)
        }
        .overlay {
            TouchDownArea { time in sync.tap(at: time) }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("tap-along")
        .accessibilityAction { sync.tap(at: CACurrentMediaTime()) }
    }

    /// The buttons that correct the delay.
    private func correction(of sync: SyncModel) -> some View {
        HStack(spacing: Theme.margin) {
            stepButton("Earlier", symbol: "minus", step: -SyncModel.step, of: sync)
            Text("\(Int((sync.delay * Metrics.milliseconds).rounded())) ms")
                .font(.system(size: Metrics.numberSize, weight: .medium))
                .monospacedDigit()
                .frame(minWidth: Metrics.numberWidth)
                .accessibilityIdentifier("delay")
            stepButton("Later", symbol: "plus", step: SyncModel.step, of: sync)
            Spacer(minLength: 0)
            Button("Reset") { sync.set(0) }
                .frame(minHeight: Theme.touchSize)
                .contentShape(.rect)
                .buttonStyle(.plain)
                .foregroundStyle(.mutedInk)
        }
    }

    /// A button that corrects the delay by one step.
    private func stepButton(
        _ title: String,
        symbol: String,
        step: TimeInterval,
        of sync: SyncModel
    ) -> some View {
        Button(title, systemImage: symbol) { sync.set(sync.delay + step) }
            .buttonStyle(DrumButtonStyle(size: Theme.touchSize))
            .buttonRepeatBehavior(.enabled)
    }
}
