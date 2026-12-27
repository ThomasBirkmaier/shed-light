import SwiftUI

/// The practice screen of an iPhone on its side.
///
/// The notes and the song have the whole display except for a strip beside the camera island, where the tempo and the
/// levels live.
struct WidePractice: View {
    /// The measures of the screen in points.
    private enum Metrics {
        static let songLineHeight: CGFloat = 138
        /// The space above the content, and below what stands on the line of the song.
        static let edge: CGFloat = 14
        /// The space at the side without the island, on the left where the names of the drums stand, and on the right.
        static let left: CGFloat = 14
        static let right: CGFloat = 30
        /// How far the sign of the button to the library stands nearer to the corner than its touch area.
        static let buttonShift: CGFloat = 2
    }

    /// The state of the app.
    let app: AppModel
    /// What the drummer practices.
    let model: PracticeModel
    /// Tells whether the iPhone has a camera island.
    let hasIsland: Bool
    /// Opens the settings for the click, or closes them.
    let switchClick: () -> Void
    /// Opens the measurement of the sound.
    let openSync: () -> Void

    /// Tells whether the drummer wants less motion.
    @Environment(\.accessibilityReduceMotion)
    private var hasLessMotion: Bool

    var body: some View {
        GeometryReader { display in
            content(
                IslandGeometry(
                    size: display.size,
                    isLeft: model.island.isLeft,
                    hasIsland: hasIsland,
                    isAway: app.isLibraryVisible,
                    progress: model.island.progress
                )
            )
        }
        .ignoresSafeArea()
        .background { IslandSideReader(island: model.island) }
        .onChange(of: hasLessMotion, initial: true) {
            model.island.hasMotion = !hasLessMotion
        }
        .onChange(of: app.isLibraryOpen || app.showsHints, initial: true) {
            if !app.isLibraryOpen, !app.showsHints, !app.settings.knowsIsland {
                app.settings.knowsIsland = true
                model.island.greet()
            }
        }
    }

    /// The words that the drummer needs now and then.
    ///
    /// They lie on the line for the marked bars, which would strike them through without their ground.
    private var hints: some View {
        HStack(spacing: 0) {
            NewsHint(model: model)
                .frame(minHeight: Theme.touchSize)
                .padding(.leading, Theme.margin)
            SoundHint(app: app, open: openSync)
                .padding(.leading, Theme.margin)
            CheckHint(app: app, model: model)
                .padding(.leading, Theme.margin)
        }
        // A finger beside a button belongs to the notes.
        .background { Color.stage.allowsHitTesting(false) }
    }

    /// The notes above the song, and the controls beside them.
    private func content(_ geometry: IslandGeometry) -> some View {
        let leading: CGFloat = geometry.isLeft ? geometry.margin : Metrics.left
        let trailing: CGFloat = geometry.isLeft ? Metrics.right : geometry.margin
        return ZStack(alignment: .topLeading) {
            VStack(spacing: 0) {
                NotesStage(model: model)
                SongLine(model: model, foot: Metrics.edge)
                    .frame(height: Metrics.songLineHeight)
            }
            .padding(.top, Metrics.edge)
            .padding(.leading, leading)
            .padding(.trailing, trailing)
            IslandControls(app: app, model: model, geometry: geometry, switchClick: switchClick)
            // The strip that opens the controls reaches below the buttons, so they lie above it.
            HStack(alignment: .top, spacing: 0) {
                LibraryButton(app: app)
                    .offset(x: -Metrics.buttonShift, y: -Metrics.buttonShift)
                Spacer(minLength: 0)
                hints
            }
            .padding(.top, Metrics.edge)
            .padding(.leading, leading)
            .padding(.trailing, trailing)
        }
        .background(alignment: .bottom) {
            // The ground goes on below the small levels beside the island, so that it has no edge at the side.
            SongGround(height: Metrics.songLineHeight)
                .offset(y: SongGround.reach)
        }
    }
}
