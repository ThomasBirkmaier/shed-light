import SwiftUI

/// The value that a finger changes, large beside the finger, because nobody sees what lies below it.
struct ValueBubble: View {
    /// The measures of the bubble in points unless a comment says otherwise.
    private enum Metrics {
        static let size: CGFloat = 116
        static let valueSize: CGFloat = 40
        static let valueTracking: CGFloat = -1.4
        /// The size of a word instead of a number.
        static let wordSize: CGFloat = 25
        /// The room for the value, and how much it shrinks to fit in there.
        static let valueWidth: CGFloat = 80
        static let smallestScale: CGFloat = 0.5
        static let nameOpacity: Double = 0.75
        /// The ring that shows how large the value is.
        static let ringWidth: CGFloat = 4
        static let gap: CGFloat = 10
        /// The ground around the ring, which sets it apart from what lies below.
        static let margin: CGFloat = 5
        /// The space between the finger and the bubble: above it, or beside it if the iPhone lies on its side.
        static let spaceAbove: CGFloat = 46
        static let spaceBeside: CGFloat = 52
        /// The space where there is no room above: below the finger, and to its left.
        static let spaceBelow: CGFloat = 26
        static let spaceLeft: CGFloat = 30
        /// The height below which there is no room beside a finger if the iPhone lies on its side: over the notes,
        /// where the bubble would hide the line that the finger marks, and in the column at the right.
        static let leastHeight: CGFloat = 110
        static let leastColumnHeight: CGFloat = 70
        /// The width of the right side of the screen that belongs to the column.
        static let columnReach: CGFloat = 200
        /// The space between the bubble and the edge of the screen.
        static let edge: CGFloat = 8
        static let sideEdge: CGFloat = 10
        /// The size from which the bubble grows, and how long that takes in seconds.
        static let hiddenScale: CGFloat = 0.5
        static let growthTime: TimeInterval = 0.2
        static let bounce: Double = 0.25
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

    var body: some View {
        GeometryReader { geometry in
            if let bubble: Bubble = model.bubble {
                disc(for: bubble)
                    .position(center(for: bubble.point, in: geometry.size))
                    .transition(transition)
            }
        }
        .ignoresSafeArea()
        .animation(.spring(duration: Metrics.growthTime, bounce: Metrics.bounce), value: model.bubble == nil)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// How the bubble appears.
    private var transition: some Transition {
        OpacityTransition().combined(with: ScaleTransition(hasLessMotion ? 1 : Metrics.hiddenScale))
    }

    /// The bubble with a value.
    private func disc(for bubble: Bubble) -> some View {
        let isNumber: Bool = Int(bubble.value) != nil
        return VStack(spacing: Theme.smallSpacing) {
            Text(bubble.value)
                .font(.system(size: isNumber ? Metrics.valueSize : Metrics.wordSize, weight: .semibold))
                .tracking(Metrics.valueTracking)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(Metrics.smallestScale)
                .frame(maxWidth: Metrics.valueWidth)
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

    /// Returns the middle of the bubble for a finger: where the hand does not cover it.
    private func center(for finger: CGPoint, in size: CGSize) -> CGPoint {
        let radius: CGFloat = Metrics.size.half
        let isInColumn: Bool = finger.x > size.width - Metrics.columnReach
        let hasNoRoom: Bool =
            isWide
            ? finger.y < (isInColumn ? Metrics.leastColumnHeight : Metrics.leastHeight)
            : finger.y - Metrics.size - Metrics.spaceAbove < Metrics.edge
        if hasNoRoom {
            return CGPoint(
                x: max(Metrics.edge, finger.x - Metrics.size - Metrics.spaceLeft) + radius,
                y: finger.y + Metrics.spaceBelow + radius
            )
        }
        if isWide {
            let last: CGFloat = size.height - Metrics.edge - radius
            return CGPoint(
                x: max(Metrics.edge, finger.x - Metrics.size - Metrics.spaceBeside) + radius,
                y: min(max(finger.y, Metrics.edge + radius), last)
            )
        }
        let last: CGFloat = size.width - Metrics.sideEdge - radius
        return CGPoint(
            x: min(max(finger.x, Metrics.sideEdge + radius), last),
            y: finger.y - Metrics.spaceAbove - radius
        )
    }
}
