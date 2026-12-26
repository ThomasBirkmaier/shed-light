import SwiftUI

/// The tempo and the levels on their way between the camera island and the open shape.
struct IslandValues: View {
    /// The measures in points unless a comment says otherwise.
    private enum Metrics {
        /// The size of the unit below the small number.
        static let unitSize: CGFloat = 10
        static let unitTracking: CGFloat = 0.2
        static let unitOpacity: Double = 0.6
    }

    /// The tempo in beats per minute.
    let tempo: Int
    /// The loudness of each part of the sound.
    let sound: SoundSettings
    /// The parts of the sound in their order.
    let parts: [LevelPart]
    /// Knows on which control a finger lies.
    let held: HeldValueModel
    /// Where everything stands.
    let geometry: IslandGeometry

    /// Tells whether the drummer wants less motion.
    @Environment(\.accessibilityReduceMotion)
    private var hasLessMotion: Bool

    /// How the number goes while a loudness takes its place.
    private var roll: RollTransition { RollTransition(edge: .top, hasLessMotion: hasLessMotion) }

    var body: some View {
        let isReplaced: Bool = held.part != nil
        ZStack(alignment: .topLeading) {
            ReadingNumber(number: String(tempo), style: .island)
                .visualEffect { [geometry] number, proxy in
                    let place: CGPoint = geometry.number(ofSize: proxy.size)
                    return
                        number
                        .scaleEffect(geometry.numberScale, anchor: .topLeading)
                        .offset(x: place.x, y: place.y)
                }
                .opacity(isReplaced ? 0 : 1)
                .offset(y: isReplaced ? roll.way : 0)
                .animation(.easeOut(duration: RollTransition.time), value: isReplaced)
            Text("BPM")
                .font(.system(size: Metrics.unitSize, weight: .semibold))
                .tracking(Metrics.unitTracking)
                .opacity(Metrics.unitOpacity * geometry.unitOpacity)
                .fixedSize()
                .position(geometry.unit)
            ForEach(Array(parts.enumerated()), id: \.element) { index, part in
                let level: SoundLevel = sound[keyPath: part.level]
                ValueBar(
                    share: level.value,
                    notch: nil,
                    axis: .vertical,
                    isMuted: level.isMuted,
                    isDragged: held.part == part
                )
                .modifier(Receding(isAway: held.isAnother(part)))
                .placed(in: geometry.bar(index, of: parts.count))
            }
        }
        .foregroundStyle(.ink)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
