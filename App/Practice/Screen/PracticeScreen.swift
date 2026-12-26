import PracticeCore
import SwiftUI

/// The screen on which a drummer practices a song: the notes on top, and everything to touch below or beside them.
struct PracticeScreen: View {
    /// The measures of the screen in points, on an upright iPhone unless a comment says otherwise.
    private enum Metrics {
        static let titleHeight: CGFloat = 40
        static let titleSpace: CGFloat = 10
        static let songLineHeight: CGFloat = 138
        static let levelsHeight: CGFloat = 58
        static let buttonsHeight: CGFloat = 74
        static let playSize: CGFloat = 66
        static let clickSize: CGFloat = 48
        /// The measures on an iPhone on its side.
        static let wideSongLineHeight: CGFloat = 124
        static let wideTop: CGFloat = 14
        static let widePlaySize: CGFloat = 64
        static let wideClickSize: CGFloat = 44
        /// The width of the column at the right, and the space between its line and its content.
        static let columnWidth: CGFloat = 148
        static let columnSpace: CGFloat = 14
        /// The least distance of the content from the edges at the sides.
        static let wideSides: CGFloat = 20
        /// The space above the levels, and their largest height.
        static let levelSpace: CGFloat = 20
        static let wideLevelsHeight: CGFloat = 168
        /// The space between the edge and the words for the parts of the song.
        static let wordSpace: CGFloat = 32
        /// The least distance of the content from the lower edge.
        static let bottom: CGFloat = 12
        static let lineWidth: CGFloat = 1
        /// The distance of the panel for the click from the edges.
        static let panelSpace: CGFloat = 10
        /// How long the panel needs to appear, in seconds.
        static let panelTime: TimeInterval = 0.18
    }

    /// The state of the app.
    let app: AppModel
    /// What the drummer practices.
    let model: PracticeModel

    /// Tells whether the panel for the click is open.
    @State private var isClickOpen: Bool = false
    /// Tells whether the measurement of the sound is open.
    @State private var isSyncOpen: Bool = false
    /// Tells whether the iPhone lies on its side.
    @Environment(\.verticalSizeClass)
    private var verticalSizeClass: UserInterfaceSizeClass?

    /// Tells whether the iPhone lies on its side.
    private var isWide: Bool { verticalSizeClass == .compact }

    var body: some View {
        ZStack {
            Pedal(model: model)
                .frame(width: 0, height: 0)
            if isWide {
                wideContent
            } else {
                uprightContent
            }
            if isClickOpen {
                ClickPanel(app: app, model: model, isWide: isWide) { isClickOpen = false }
                    .padding(Metrics.panelSpace)
            }
        }
        .overlay { ValueBubble(model: model.bubble, isWide: isWide) }
        .background(.stage)
        .foregroundStyle(.ink)
        .persistentSystemOverlays(.hidden)
        .animation(.easeOut(duration: Metrics.panelTime), value: isClickOpen)
        .sheet(isPresented: $isSyncOpen) {
            NavigationStack {
                SyncScreen(app: app)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { isSyncOpen = false }
                        }
                    }
            }
            .tint(.ink)
        }
        .onChange(of: model.session.isPlaying, initial: true) {
            // A drummer does not touch the iPhone while playing, so the display must stay on.
            UIApplication.shared.isIdleTimerDisabled = model.session.isPlaying
        }
    }

    /// The screen of an upright iPhone.
    private var uprightContent: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                libraryButton
                Text(model.title)
                    .font(.system(size: Theme.TextSize.body, weight: .semibold))
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                SoundHint(app: app) { isSyncOpen = true }
            }
            .padding(.leading, Metrics.titleSpace)
            .padding(.trailing, Theme.screenMargin)
            .frame(height: Metrics.titleHeight)
            NotesStage(model: model)
                .padding(.leading, Theme.screenMargin)
            ScopeWords(model: model, isWide: false)
                .padding(.horizontal, Theme.screenMargin)
            SongLine(model: model)
                .frame(height: Metrics.songLineHeight)
                .overlay(alignment: .bottom) { hairline }
            Group {
                TempoControl(model: model, isWide: false)
                    .overlay(alignment: .bottom) { hairline }
                LevelControls(app: app, bubble: model.bubble, isWide: false)
                    .frame(height: Metrics.levelsHeight)
                PlayButton(model: model, size: Metrics.playSize)
                    .frame(maxWidth: .infinity)
                    .overlay(alignment: .trailing) { clickButton(size: Metrics.clickSize) }
                    .frame(height: Metrics.buttonsHeight)
            }
            .padding(.horizontal, Theme.screenMargin)
        }
        .modifier(LeastMargins(sides: 0, bottom: Metrics.bottom))
    }

    /// The screen of an iPhone on its side.
    private var wideContent: some View {
        HStack(spacing: 0) {
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    libraryButton
                        .padding(.leading, Metrics.wordSpace - Theme.touchSize)
                    ScopeWords(model: model, isWide: true)
                        .padding(.leading, Theme.margin)
                    SoundHint(app: app) { isSyncOpen = true }
                        .padding(.leading, Theme.margin)
                }
                .padding(.trailing, Theme.margin)
                NotesStage(model: model)
                SongLine(model: model)
                    .frame(height: Metrics.wideSongLineHeight)
                    // The line of the song ends at the edge of the display, below the cameras.
                    .ignoresSafeArea(edges: .leading)
            }
            Rectangle()
                .fill(.hairline)
                .frame(width: Metrics.lineWidth)
            column
                .frame(width: Metrics.columnWidth)
                .padding(.leading, Metrics.columnSpace)
        }
        .padding(.top, Metrics.wideTop)
        .modifier(LeastMargins(sides: Metrics.wideSides, bottom: Metrics.bottom))
    }

    /// The controls beside the notes on an iPhone on its side.
    private var column: some View {
        VStack(spacing: 0) {
            TempoControl(model: model, isWide: true)
            LevelControls(app: app, bubble: model.bubble, isWide: true)
                .frame(maxHeight: Metrics.wideLevelsHeight)
                .padding(.top, Metrics.levelSpace)
            Spacer(minLength: Theme.spacing)
            HStack {
                clickButton(size: Metrics.wideClickSize)
                Spacer()
                PlayButton(model: model, size: Metrics.widePlaySize)
            }
        }
    }

    /// Goes back to the songs; the song plays on.
    private var libraryButton: some View {
        Button("Songs", systemImage: "chevron.down") { app.isLibraryOpen = true }
            .labelStyle(.iconOnly)
            .font(.system(size: Theme.TextSize.button))
            .frame(width: Theme.touchSize, height: Theme.touchSize)
            .contentShape(.rect)
            .buttonStyle(.plain)
            .accessibilityIdentifier("songs")
    }

    /// A thin line between two groups.
    private var hairline: some View {
        Rectangle()
            .fill(.hairline)
            .frame(height: Metrics.lineWidth)
    }

    /// Opens the settings for the click.
    private func clickButton(size: CGFloat) -> some View {
        Button("Click", systemImage: "metronome") { isClickOpen = true }
            .buttonStyle(DrumButtonStyle(size: size))
            .accessibilityIdentifier("click")
    }
}
