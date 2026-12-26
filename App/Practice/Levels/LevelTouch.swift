import SwiftUI

/// Mutes a part of the sound with a tap, and changes its loudness with a finger that moves along its bar.
struct LevelTouch: ViewModifier {
    /// How far a finger moves before the loudness follows, in points.
    private static let dragStart: CGFloat = 10
    /// The change with one step of VoiceOver, as a share of the full loudness.
    private static let step: Double = 0.05

    /// The name of the part.
    let name: String
    /// The direction in which the bar grows: to the right or up.
    let axis: Axis
    /// The length of the bar in points.
    let length: CGFloat
    /// How loud the part is.
    @Binding var level: SoundLevel
    /// Tells whether a finger changes the loudness.
    @Binding var isDragged: Bool
    /// Shows the loudness beside the finger.
    let bubble: BubbleModel

    /// The finger that changes the loudness, or nothing if none does.
    @State private var finger: LevelDrag?

    func body(content: Content) -> some View {
        content
            .contentShape(.rect)
            .onTapGesture { level.isMuted.toggle() }
            .gesture(
                DragGesture(minimumDistance: Self.dragStart, coordinateSpace: .global)
                    .onChanged(follow)
                    .onEnded { _ in
                        finger = nil
                        isDragged = false
                        bubble.release()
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
                    level = SoundLevel(value: (level.value - Self.step).clamped(to: 0...1))

                case .increment:
                    level = SoundLevel(value: (level.value + Self.step).clamped(to: 0...1))

                @unknown default:
                    break
                }
            }
    }

    /// Changes the loudness with the finger: to the right or up is louder.
    private func follow(_ drag: DragGesture.Value) {
        let current: LevelDrag =
            finger ?? LevelDrag(from: level, after: drag.translation, isUpright: axis == .vertical)
        finger = current
        isDragged = true
        level = current.level(after: drag.translation, onBarOfLength: length)
        bubble.show(Bubble(of: level, name: name, point: drag.location))
    }
}
