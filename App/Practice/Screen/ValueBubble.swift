import SwiftUI

/// The value that a finger changes, large beside the finger, because nobody sees what lies below it.
struct ValueBubble: View {
    /// The measures of the bubble in points unless a comment says otherwise.
    private enum Metrics {
        static let size: CGFloat = 116
        static let valueSize: CGFloat = 40
        static let valueTracking: CGFloat = -1.4
        /// The room for the value, and how much it shrinks to fit in there.
        static let valueWidth: CGFloat = 80
        static let smallestScale: CGFloat = 0.5
        static let nameOpacity: Double = 0.75
        /// The ring that shows how large the value is.
        static let ringWidth: CGFloat = 4
        static let gap: CGFloat = 10
        /// The ground around the ring, which sets it apart from what lies below.
        static let margin: CGFloat = 5
        /// The size to which the bubble shrinks while it fades, and how long that takes in seconds.
        static let hiddenScale: CGFloat = 0.4
        static let fadeTime: TimeInterval = 0.12
        /// A quarter of a turn back, so that the ring starts at the top.
        static let ringStart: Angle = .degrees(quarterTurn)

        private static let quarterTurn: Double = -90
    }

    /// Knows the value.
    let model: BubbleModel
    /// Tells whether the iPhone lies on its side.
    let isWide: Bool

    /// Tells whether the drummer wants less motion.
    @Environment(\.accessibilityReduceMotion)
    private var hasLessMotion: Bool
    /// Tells whether the screen is light or dark.
    @Environment(\.colorScheme)
    private var colorScheme: ColorScheme

    /// The look that the screen does not have.
    private var otherScheme: ColorScheme { colorScheme == .dark ? .light : .dark }

    /// Tells whether no finger changes a value any more.
    private var isGone: Bool { model.bubble == nil }

    var body: some View {
        GeometryReader { geometry in
            if let bubble: Bubble = model.bubble {
                disc(for: bubble)
                    .position(
                        BubblePlace(size: Metrics.size, screen: geometry.size, isWide: isWide)
                            .center(beside: bubble.point)
                    )
                    .transition(transition)
            }
        }
        .ignoresSafeArea()
        // The bubble is there at once, so that the app never seems to wait, and only its end is a short motion.
        .animation(isGone ? .easeOut(duration: Metrics.fadeTime) : nil, value: isGone)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// How the bubble goes.
    private var transition: some Transition {
        OpacityTransition().combined(with: ScaleTransition(hasLessMotion ? 1 : Metrics.hiddenScale))
    }

    /// The bubble with a value.
    private func disc(for bubble: Bubble) -> some View {
        VStack(spacing: Theme.smallSpacing) {
            Text(bubble.value)
                .font(.system(size: Metrics.valueSize, weight: .semibold))
                .tracking(Metrics.valueTracking)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(Metrics.smallestScale)
                .frame(maxWidth: Metrics.valueWidth)
                .foregroundStyle(bubble.isMuted ? .mutedRed : .stage)
                // The bubble is dark on a light screen and light on a dark one, so it takes the red of the other look.
                .environment(\.colorScheme, bubble.isMuted ? otherScheme : colorScheme)
            Text(bubble.name)
                .font(.system(size: Theme.TextSize.choice))
                .opacity(Metrics.nameOpacity)
        }
        .foregroundStyle(.stage)
        .frame(width: Metrics.size, height: Metrics.size)
        .background {
            Circle()
                .fill(.stage)
                .padding(-Metrics.margin)
            Circle()
                .fill(.ink)
                .padding(Metrics.gap)
            Circle()
                .strokeBorder(.faintInk)
            Circle()
                .inset(by: Metrics.ringWidth.half)
                .trim(from: 0, to: bubble.share.clamped(to: 0...1))
                .stroke(.ink, lineWidth: Metrics.ringWidth)
                .rotationEffect(Metrics.ringStart)
        }
    }
}
