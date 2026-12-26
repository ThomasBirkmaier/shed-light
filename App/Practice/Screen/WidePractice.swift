import SwiftUI

/// The practice screen of an iPhone on its side.
///
/// The notes and the song have the whole display except for a strip beside the camera island, where the tempo and the
/// levels live.
struct WidePractice: View {
    /// The measures of the screen in points.
    private enum Metrics {
        static let songLineHeight: CGFloat = 124
        /// The space above and below the content.
        static let edge: CGFloat = 14
        /// The space at the side without the island, on the left where the names of the drums stand, and on the right.
        static let left: CGFloat = 14
        static let right: CGFloat = 30
        /// How far the sign of the button to the library stands nearer to the corner than its touch area.
        static let buttonShift: CGFloat = 2
        /// The least room at the sides of a display with an island.
        static let islandRoom: CGFloat = 55
    }

    /// The state of the app.
    let app: AppModel
    /// What the drummer practices.
    let model: PracticeModel
    /// Opens the settings for the click.
    let openClick: () -> Void
    /// Opens the measurement of the sound.
    let openSync: () -> Void

    /// Tells whether the drummer wants less motion.
    @Environment(\.accessibilityReduceMotion)
    private var hasLessMotion: Bool

    var body: some View {
        GeometryReader { safe in
            let hasIsland: Bool = safe.safeAreaInsets.leading > Metrics.islandRoom
            GeometryReader { display in
                content(
                    IslandGeometry(
                        size: display.size,
                        isLeft: model.island.isLeft,
                        hasIsland: hasIsland,
                        progress: model.island.progress
                    )
                )
            }
            .ignoresSafeArea()
        }
        .background { IslandSideReader(island: model.island) }
        .onChange(of: hasLessMotion, initial: true) {
            model.island.hasMotion = !hasLessMotion
        }
        .onChange(of: app.isLibraryOpen, initial: true) {
            if !app.isLibraryOpen, !app.settings.knowsIsland {
                app.settings.knowsIsland = true
                model.island.greet()
            }
        }
    }

    /// The notes above the song, and the controls beside them.
    private func content(_ geometry: IslandGeometry) -> some View {
        ZStack(alignment: .topLeading) {
            VStack(spacing: 0) {
                NotesStage(model: model)
                SongLine(model: model)
                    .frame(height: Metrics.songLineHeight)
            }
            .overlay(alignment: .topLeading) {
                LibraryButton(app: app)
                    .offset(x: -Metrics.buttonShift, y: -Metrics.buttonShift)
            }
            .overlay(alignment: .topTrailing) { SoundHint(app: app, open: openSync) }
            .padding(.vertical, Metrics.edge)
            .padding(.leading, geometry.isLeft ? geometry.margin : Metrics.left)
            .padding(.trailing, geometry.isLeft ? Metrics.right : geometry.margin)
            IslandControls(app: app, model: model, geometry: geometry, openClick: openClick)
        }
    }
}
