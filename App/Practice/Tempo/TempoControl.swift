import PracticeCore
import SwiftUI

/// The tempo below the notes of an upright iPhone: a finger that moves to the side anywhere on it changes it, and a tap
/// leads to the original one and back.
///
/// While a finger holds a loudness, its number stands at the place of the tempo.
struct TempoControl: View {
    /// The height of the number and of the bar in points.
    private enum Metrics {
        static let height: CGFloat = 72
        static let barHeight: CGFloat = 42
    }

    /// What the drummer practices.
    let model: PracticeModel
    /// How loud each part of the sound is.
    let sound: SoundSettings

    var body: some View {
        let isHeld: Bool = model.held.part != nil
        VStack(spacing: 0) {
            HStack(spacing: Theme.spacing) {
                HeldReading(part: model.held.part, sound: sound, style: .upright) {
                    TempoReading(tempo: model.shown.beatsPerMinute, style: .upright, showsNumber: true)
                }
                Spacer(minLength: 0)
                OriginalTempo(wording: PracticeWording(session: model.shown), size: Theme.TextSize.body)
                    .modifier(Receding(isAway: isHeld))
            }
            .frame(height: Metrics.height)
            TempoBar(session: model.shown, isDragged: model.held.value == .tempo)
                .frame(height: Metrics.barHeight, alignment: .top)
                .modifier(Receding(isAway: isHeld))
        }
        .modifier(TempoTouch(model: model))
    }
}
