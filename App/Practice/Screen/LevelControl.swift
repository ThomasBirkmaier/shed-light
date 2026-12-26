import SwiftUI

/// The loudness of one part of the sound: a tap mutes it, and a finger that moves along the bar changes it.
struct LevelControl: View {
    /// The measures of the control in points unless a comment says otherwise.
    private enum Metrics {
        static let spacing: CGFloat = 7
        static let barHeight: CGFloat = 12
        /// The space between a standing bar and its name, the size of the name and the height of its line.
        static let standingSpacing: CGFloat = 6
        static let standingNameSize: CGFloat = 12.5
        static let standingNameHeight: CGFloat = 18
        /// How far a finger moves before the loudness follows.
        static let dragStart: CGFloat = 10
        /// The change with one step of VoiceOver, as a share of the full loudness.
        static let step: Double = 0.05
        /// The full loudness as the number that the drummer reads.
        static let full: Double = 100
    }

    /// The name of the part.
    let name: String
    /// Tells whether the iPhone lies on its side, where the bar stands.
    let isWide: Bool
    /// How loud the part is.
    @Binding var level: SoundLevel
    /// Shows the loudness beside the finger.
    let bubble: BubbleModel

    /// The finger that changes the loudness, or nothing if none does.
    @State private var finger: LevelDrag?
    /// The length of the bar in points.
    @State private var length: CGFloat = 1

    /// The bar.
    private var bar: some View {
        ValueBar(
            share: level.value,
            notch: nil,
            axis: isWide ? .vertical : .horizontal,
            isActive: !level.isMuted,
            isDragged: finger != nil
        )
        .onGeometryChange(for: CGFloat.self) { geometry in
            max(geometry.size.width, geometry.size.height)
        } action: { length in
            self.length = length
        }
    }

    var body: some View {
        Group {
            if isWide {
                standing
            } else {
                lying
            }
        }
        .foregroundStyle(level.isMuted ? .mutedInk : .ink)
        .fontWeight(level.isMuted ? .regular : .semibold)
        .lineLimit(1)
        .contentShape(.rect)
        .onTapGesture(coordinateSpace: .global) { point in
            level.isMuted.toggle()
            showBubble(at: point)
            bubble.release(after: BubbleModel.stay)
        }
        .gesture(
            DragGesture(minimumDistance: Metrics.dragStart, coordinateSpace: .global)
                .onChanged(follow)
                .onEnded { _ in
                    finger = nil
                    bubble.release(after: BubbleModel.stay)
                }
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(name)
        .accessibilityValue(
            level.isMuted ? "muted" : level.value.formatted(.percent.precision(.fractionLength(0)))
        )
        .accessibilityHint("Mutes this part or lets it sound again")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { level.isMuted.toggle() }
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .decrement:
                level = SoundLevel(value: (level.value - Metrics.step).clamped(to: 0...1))

            case .increment:
                level = SoundLevel(value: (level.value + Metrics.step).clamped(to: 0...1))

            @unknown default:
                break
            }
        }
    }

    /// The control on an upright iPhone: the name above the bar.
    private var lying: some View {
        VStack(alignment: .leading, spacing: Metrics.spacing) {
            HStack(spacing: 0) {
                Text(name)
                Spacer(minLength: 0)
                if level.isMuted {
                    Text("muted")
                }
            }
            .font(.system(size: Theme.TextSize.detail))
            bar
                .frame(height: Metrics.barHeight)
        }
        .frame(height: Theme.touchSize)
    }

    /// The control on an iPhone on its side: the name below the standing bar.
    private var standing: some View {
        VStack(spacing: Metrics.standingSpacing) {
            bar
            Text(name)
                .font(.system(size: Metrics.standingNameSize))
                .strikethrough(level.isMuted)
                .frame(height: Metrics.standingNameHeight)
        }
        .frame(maxWidth: .infinity)
    }

    /// Changes the loudness with the finger: to the right or up is louder.
    private func follow(_ drag: DragGesture.Value) {
        let current: LevelDrag =
            finger ?? LevelDrag(from: level, after: drag.translation, isUpright: isWide)
        finger = current
        level = current.level(after: drag.translation, onBarOfLength: length)
        showBubble(at: drag.location)
    }

    /// Shows the loudness beside the finger.
    private func showBubble(at point: CGPoint) {
        let number: Int = .init((level.value * Metrics.full).rounded())
        bubble.show(
            Bubble(
                value: level.isMuted ? "muted" : String(number),
                name: name,
                share: level.heard,
                point: point
            )
        )
    }
}
