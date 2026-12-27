import SwiftUI

/// The practice screen of an upright iPhone: the notes on top, and everything to touch below them.
struct UprightPractice: View {
    /// The measures of the screen in points.
    private enum Metrics {
        static let titleHeight: CGFloat = 40
        static let titleSpace: CGFloat = 10
        static let songLineHeight: CGFloat = 138
        /// The space between the ground of the song and the number of the tempo.
        static let tempoSpace: CGFloat = 12
        static let levelsHeight: CGFloat = 60
        /// The least distance of the content from the lower edge.
        static let bottom: CGFloat = 12
    }

    /// The state of the app.
    let app: AppModel
    /// What the drummer practices.
    let model: PracticeModel
    /// Opens the settings for the click, or closes them.
    let switchClick: () -> Void
    /// Opens the measurement of the sound.
    let openSync: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                LibraryButton(app: app)
                Text(app.title)
                    .font(.system(size: Theme.TextSize.body, weight: .semibold))
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                NewsHint(model: model)
                    .padding(.leading, Theme.spacing)
                SoundHint(app: app, open: openSync)
                    .padding(.leading, Theme.spacing)
                CheckHint(app: app, model: model)
                    .padding(.leading, Theme.spacing)
            }
            .padding(.leading, Metrics.titleSpace)
            .padding(.trailing, Theme.screenMargin)
            .frame(height: Metrics.titleHeight)
            NotesStage(model: model)
                .padding(.leading, Theme.screenMargin)
            SongLine(model: model, foot: 0)
                .frame(height: Metrics.songLineHeight)
                .background { SongGround(height: Metrics.songLineHeight) }
                // The soft edge of the ground lies behind the notes.
                .zIndex(-1)
            Group {
                TempoControl(model: model, sound: app.settings.sound)
                    .padding(.top, Metrics.tempoSpace)
                LevelControls(app: app, held: model.held, switchClick: switchClick)
                    .frame(height: Metrics.levelsHeight)
            }
            .padding(.horizontal, Theme.screenMargin)
        }
        .modifier(LeastMargins(sides: 0, bottom: Metrics.bottom))
    }
}
