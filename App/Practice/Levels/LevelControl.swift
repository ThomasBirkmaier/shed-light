import SwiftUI

/// The loudness of one part of the sound on an upright iPhone: its name above a lying bar.
struct LevelControl: View {
    /// The measures of the control in points.
    private enum Metrics {
        static let spacing: CGFloat = 7
        static let barHeight: CGFloat = 12
    }

    /// The name of the part.
    let name: String
    /// How loud the part is.
    @Binding var level: SoundLevel
    /// Shows the loudness beside the finger.
    let bubble: BubbleModel

    /// Tells whether a finger changes the loudness.
    @State private var isDragged: Bool = false
    /// The length of the bar in points.
    @State private var length: CGFloat = 1

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacing) {
            LevelName(name: name, isMuted: level.isMuted, size: Theme.TextSize.detail)
            ValueBar(
                share: level.value,
                notch: nil,
                axis: .horizontal,
                isMuted: level.isMuted,
                isDragged: isDragged
            )
            .frame(height: Metrics.barHeight)
            .onGeometryChange(for: CGFloat.self) { geometry in
                geometry.size.width
            } action: { length in
                self.length = length
            }
        }
        .frame(height: Theme.touchSize)
        .modifier(
            LevelTouch(
                name: name,
                axis: .horizontal,
                length: length,
                level: $level,
                isDragged: $isDragged,
                bubble: bubble
            )
        )
    }
}
