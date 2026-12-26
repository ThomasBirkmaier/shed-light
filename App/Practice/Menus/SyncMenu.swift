import QuartzCore
import SwiftUI

/// The measurement of how late the sound arrives, and its correction by hand.
struct SyncMenu: View {
    /// The height of the four blocks in points.
    private static let blockHeight: CGFloat = 64
    /// The rounding of the area for the taps.
    private static let areaRadius: CGFloat = 14
    /// The opacity of the area for the taps.
    private static let areaOpacity: Double = 0.35
    /// The opacity of a block while its click does not sound.
    private static let restingOpacity: Double = 0.35
    /// The width of the number in points.
    private static let numberWidth: CGFloat = 120
    /// The number of milliseconds in a second.
    private static let milliseconds: Double = 1_000

    /// The measurement.
    let sync: SyncModel

    /// The words below the blocks.
    private var hint: String {
        guard sync.isRunning else {
            return "Tap to start"
        }
        let missing: Int = SyncModel.neededTaps - sync.tapCount
        return missing > 0 ? "\(missing) more" : "Done. Look whether it fits."
    }

    /// The delay in words.
    private var delay: String { "\(Int((sync.delay * Self.milliseconds).rounded())) ms" }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.margin) {
            Text(
                """
                Tap eight times, each time you hear a click. After that, the blocks light up exactly \
                when the click reaches you.
                """
            )
            .font(.system(size: Theme.TextSize.setting))
            area
            correction
            MenuNote(
                text: """
                    If a block lights up too early, press plus; if it is late, press minus. \
                    The app remembers the value for each device.
                    """
            )
        }
        .onDisappear { sync.stop() }
    }

    /// The area for the taps with the four blocks.
    private var area: some View {
        VStack(spacing: Theme.margin) {
            TimelineView(.animation(paused: !sync.isRunning)) { context in
                let time: TimeInterval = CACurrentMediaTime() + context.date.timeIntervalSinceNow
                let beat: Int? = sync.beat(at: time)
                HStack(spacing: Theme.spacing) {
                    ForEach(0..<SyncModel.beatsPerBar, id: \.self) { index in
                        RoundedRectangle(cornerRadius: Theme.smallRadius)
                            .fill(index == beat ? .white : .grooveBlue)
                            .opacity(index == beat ? 1 : Self.restingOpacity)
                            .frame(height: Self.blockHeight)
                    }
                }
            }
            Text(hint)
                .font(.narrow(Theme.TextSize.button, weight: .bold))
                .foregroundStyle(.mutedInk)
        }
        .padding(Theme.margin)
        .background(.black.opacity(Self.areaOpacity), in: .rect(cornerRadius: Self.areaRadius))
        .overlay {
            TouchDownArea { time in sync.tap(at: time) }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("tap-along")
        .accessibilityAction { sync.tap(at: CACurrentMediaTime()) }
    }

    /// The buttons that correct the delay.
    private var correction: some View {
        HStack(spacing: Theme.margin) {
            stepButton("Earlier", symbol: "minus", step: -SyncModel.step)
            Text(delay)
                .font(.narrow(Theme.TextSize.tempo, weight: .heavy))
                .frame(minWidth: Self.numberWidth)
                .accessibilityIdentifier("delay")
            stepButton("Later", symbol: "plus", step: SyncModel.step)
            Spacer(minLength: 0)
            WordButton(title: "Reset", isActive: false) { sync.set(0) }
        }
    }

    /// A button that corrects the delay by one step.
    private func stepButton(_ title: String, symbol: String, step: TimeInterval) -> some View {
        Button(title, systemImage: symbol) { sync.set(sync.delay + step) }
            .labelStyle(.iconOnly)
            .frame(width: Theme.touchSize, height: Theme.touchSize)
            .background(.white.opacity(Theme.controlOpacity), in: .rect(cornerRadius: Theme.choiceRadius))
            .buttonStyle(.plain)
            .buttonRepeatBehavior(.enabled)
    }
}
