import SwiftUI

/// The place for the large number: the tempo, or the loudness that a finger holds.
struct HeldReading<Tempo: View>: View {
    /// The part of the sound that a finger holds, or nothing if none does.
    let part: LevelPart?
    /// How loud each part of the sound is.
    let sound: SoundSettings
    /// The measures.
    let style: ReadingStyle
    /// The tempo.
    @ViewBuilder let tempo: Tempo

    /// Tells whether the drummer wants less motion.
    @Environment(\.accessibilityReduceMotion)
    private var hasLessMotion: Bool

    var body: some View {
        ZStack(alignment: .leadingFirstTextBaseline) {
            if let part: LevelPart {
                LevelDisplay(reading: LevelReading(of: part, at: sound[keyPath: part.level]), style: style)
                    .transition(RollTransition(edge: .bottom, hasLessMotion: hasLessMotion))
            } else {
                tempo
                    .transition(RollTransition(edge: .top, hasLessMotion: hasLessMotion))
            }
        }
        .animation(.easeOut(duration: RollTransition.time), value: part == nil)
    }
}
