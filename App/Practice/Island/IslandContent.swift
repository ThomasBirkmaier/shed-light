import PracticeCore
import SwiftUI

/// What the open shape at the camera island shows beside the tempo and the levels, and everything to touch in it.
struct IslandContent: View {
    /// The measures in points unless a comment says otherwise.
    private enum Metrics {
        static let unitSize: CGFloat = 19
        static let unitSpacing: CGFloat = 4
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
    /// The part whose loudness a finger changes, or nothing if none does.
    @Binding var draggedPart: LevelPart?
    /// Opens the settings for the click.
    let openClick: () -> Void

    /// Tells whether a finger changes the tempo.
    @State private var isTempoDragged: Bool = false

    var body: some View {
        let parts: [LevelPart] = app.levelParts
        ZStack(alignment: .topLeading) {
            tempo
                .placed(in: geometry.tempo)
            ForEach(Array(parts.enumerated()), id: \.element) { index, part in
                level(part)
                    .placed(in: geometry.level(index, of: parts.count))
            }
            ClickButton(open: openClick)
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
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: Metrics.originalSpace) {
                HStack(alignment: .firstTextBaseline, spacing: Metrics.unitSpacing) {
                    IslandNumber(tempo: model.shown.beatsPerMinute)
                        .hidden()
                    Text("BPM")
                        .font(.system(size: Metrics.unitSize))
                        .foregroundStyle(.mutedInk)
                }
                .frame(height: Metrics.numberHeight)
                OriginalTempo(wording: PracticeWording(session: model.shown), size: Theme.TextSize.detail)
            }
            .frame(height: Metrics.wordsHeight, alignment: .top)
            TempoBar(session: model.shown, isDragged: isTempoDragged)
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .modifier(TempoTouch(model: model, isDragged: $isTempoDragged))
    }

    /// The name of a level below the place of its bar, which travels.
    private func level(_ part: LevelPart) -> some View {
        let level: Binding<SoundLevel> = $app.settings.sound[dynamicMember: part.level]
        return LevelName(name: part.rawValue, isMuted: level.wrappedValue.isMuted, size: Metrics.nameSize)
            .frame(height: Metrics.nameHeight)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            .modifier(
                LevelTouch(
                    name: part.rawValue,
                    axis: .vertical,
                    length: geometry.barLength,
                    level: level,
                    isDragged: Binding {
                        draggedPart == part
                    } set: { isDragged in
                        draggedPart = isDragged ? part : nil
                    },
                    bubble: model.bubble
                )
            )
    }
}
