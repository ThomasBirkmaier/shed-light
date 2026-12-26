import SwiftUI

/// The loudness of one part of the sound on an upright iPhone: its name above a lying bar.
struct LevelControl: View {
    /// The measures of the control in points.
    private enum Metrics {
        static let spacing: CGFloat = 7
        static let barHeight: CGFloat = 12
    }

    /// The part.
    let part: LevelPart
    /// How loud the part is.
    @Binding var level: SoundLevel
    /// Knows on which control a finger lies.
    let held: HeldValueModel

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacing) {
            LevelName(name: part.rawValue, isMuted: level.isMuted, size: Theme.TextSize.detail)
            ValueBar(
                share: level.value,
                notch: nil,
                axis: .horizontal,
                isMuted: level.isMuted,
                isDragged: held.part == part
            )
            .frame(height: Metrics.barHeight)
        }
        .frame(height: Theme.touchSize)
        .modifier(Receding(isAway: held.isAnother(part)))
        .modifier(LevelTouch(part: part, axis: .horizontal, level: $level, held: held))
    }
}
