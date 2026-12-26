import SwiftUI

/// Mutes a part of the sound with a tap, and changes its loudness with a finger that moves along its bar.
struct LevelTouch: ViewModifier {
    /// The change with one step of VoiceOver, as a share of the full loudness.
    private static let step: Double = 0.05

    /// The part.
    let part: LevelPart
    /// The direction in which the bar grows: to the right or up.
    let axis: Axis
    /// How loud the part is.
    @Binding var level: SoundLevel
    /// Knows on which control a finger lies.
    let held: HeldValueModel

    /// The finger that changes the loudness, or nothing before the first one.
    @State private var drag: LevelDrag?

    func body(content: Content) -> some View {
        content
            .modifier(
                ValueTouch(value: .level(part), isUpright: axis == .vertical, held: held) {
                    drag = LevelDrag(from: level)
                } change: { way in
                    change(after: way)
                } tap: {
                    level.isMuted.toggle()
                }
            )
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(part.rawValue)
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
    private func change(after way: Double) {
        if let new: SoundLevel = drag?.level(after: way), new != level {
            level = new
        }
    }
}
