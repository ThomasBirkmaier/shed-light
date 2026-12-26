import PracticeCore
import SwiftUI

/// What the open shape at the camera island shows beside the tempo and the levels, and everything to touch in it.
struct IslandContent: View {
    /// The measures in points unless a comment says otherwise.
    private enum Metrics {
        /// The height of the number, the space below it, and the height of both with the original tempo.
        static let numberHeight: CGFloat = 50
        static let originalSpace: CGFloat = 7
        static let wordsHeight: CGFloat = 98
        static let nameSize: CGFloat = 12.5
        static let nameHeight: CGFloat = 18
        static let gripOpacity: Double = 0.4
    }

    /// The state of the app.
    @Bindable var app: AppModel
    /// What the drummer practices.
    let model: PracticeModel
    /// Where everything stands.
    let geometry: IslandGeometry
    /// Opens the settings for the click, or closes them.
    let switchClick: () -> Void

    var body: some View {
        let parts: [LevelPart] = app.levelParts
        ZStack(alignment: .topLeading) {
            tempo
                .placed(in: geometry.tempo)
            ForEach(Array(parts.enumerated()), id: \.element) { index, part in
                level(part)
                    .placed(in: geometry.level(index, of: parts.count))
            }
            ClickButton(toggle: switchClick)
                .placed(in: geometry.button(below: parts.count))
            Capsule()
                .fill(.white.opacity(Metrics.gripOpacity))
                .placed(in: geometry.grip)
                .allowsHitTesting(false)
        }
        .foregroundStyle(.ink)
    }

    /// Everything about the tempo except its number, which travels.
    private var tempo: some View {
        let isHeld: Bool = model.held.part != nil
        return VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: Metrics.originalSpace) {
                HeldReading(part: model.held.part, sound: app.settings.sound, style: .island) {
                    TempoReading(tempo: model.shown.beatsPerMinute, style: .island, showsNumber: false)
                }
                .frame(height: Metrics.numberHeight)
                OriginalTempo(wording: PracticeWording(session: model.shown), size: Theme.TextSize.detail)
                    .modifier(Receding(isAway: isHeld))
            }
            .frame(height: Metrics.wordsHeight, alignment: .top)
            TempoBar(session: model.shown, isDragged: model.held.value == .tempo)
                .modifier(Receding(isAway: isHeld))
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .modifier(TempoTouch(model: model))
    }

    /// The name of a level below the place of its bar, which travels.
    private func level(_ part: LevelPart) -> some View {
        let level: Binding<SoundLevel> = $app.settings.sound[dynamicMember: part.level]
        return LevelName(name: part.rawValue, isMuted: level.wrappedValue.isMuted, size: Metrics.nameSize)
            .frame(height: Metrics.nameHeight)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            .modifier(Receding(isAway: model.held.isAnother(part)))
            .modifier(LevelTouch(part: part, axis: .vertical, level: level, held: model.held))
    }
}
