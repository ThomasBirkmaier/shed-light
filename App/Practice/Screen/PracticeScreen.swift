import PracticeCore
import SwiftUI

/// The screen on which a drummer practices a song.
struct PracticeScreen: View {
    /// The state of the app.
    let app: AppModel
    /// What the drummer practices.
    let model: PracticeModel

    /// The menu that is open, or nothing.
    @State private var menu: PracticeMenu?
    /// Tells whether the iPhone lies on its side.
    @Environment(\.verticalSizeClass)
    private var verticalSizeClass: UserInterfaceSizeClass?

    /// Tells whether the iPhone lies on its side.
    private var isWide: Bool { verticalSizeClass == .compact }

    var body: some View {
        ZStack {
            VStack(spacing: Theme.spacing) {
                if isWide {
                    wideContent
                } else {
                    uprightContent
                }
            }
            .padding(.horizontal, isWide ? 0 : Theme.margin)
            .padding(.top, Theme.smallSpacing)
            if let menu: PracticeMenu {
                MenuPanel(app: app, model: model, menu: menu) { menu in self.menu = menu }
            }
        }
        .background(.stage)
        .foregroundStyle(.ink)
        .persistentSystemOverlays(.hidden)
        .animation(.snappy, value: menu)
        .onChange(of: model.session.isPlaying, initial: true) {
            // A drummer does not touch the iPhone while playing, so the display must stay on.
            UIApplication.shared.isIdleTimerDisabled = model.session.isPlaying
        }
    }

    /// Opens the list of the songs.
    private var libraryButton: some View {
        Button("Songs", systemImage: "music.note.list") {
            model.stop()
            app.isLibraryOpen = true
        }
        .labelStyle(.iconOnly)
        .foregroundStyle(.mutedInk)
        .frame(width: Theme.touchSize, height: Theme.touchSize)
        .contentShape(.rect)
        .buttonStyle(.plain)
        .opacity(model.session.isPlaying ? Theme.restingOpacity : 1)
    }

    /// The screen of an iPhone on its side: the notes get all the width.
    @ViewBuilder private var wideContent: some View {
        HStack(spacing: Theme.spacing) {
            libraryButton
            NowLine(model: model)
            if let overview: OverviewModel = model.overview {
                OverviewButtons(model: model, overview: overview)
            } else {
                PlaybackChips(model: model, menu: $menu)
                    .padding(.leading, Theme.margin + Theme.margin)
                // The space sets the menus apart from what the words before them switch.
                MenuButtons(model: model, menu: $menu, spacing: Theme.spacing)
                    .padding(.leading, Theme.margin)
            }
        }
        .frame(height: Theme.touchSize)
        stage
        HStack(spacing: Theme.spacing) {
            TransportButtons(model: model)
            TempoControl(model: model)
                .frame(width: TempoControl.wideWidth)
            if let overview: OverviewModel = model.overview {
                OverviewPlace(model: model, overview: overview)
                OverviewLoopButton(model: model, overview: overview, isWide: true)
            } else {
                StageTabs(model: model)
                StepButton(model: model, isWide: true)
            }
        }
    }

    /// The screen of an upright iPhone.
    @ViewBuilder private var uprightContent: some View {
        HStack(spacing: Theme.spacing) {
            libraryButton
            Text(model.title)
                .font(.narrow(Theme.TextSize.button, weight: .semibold))
                .foregroundStyle(.mutedInk)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let overview: OverviewModel = model.overview {
                OverviewButtons(model: model, overview: overview)
            } else {
                MenuButtons(model: model, menu: $menu)
            }
        }
        .frame(height: Theme.touchSize)
        NowLine(model: model)
        stage
        if let overview: OverviewModel = model.overview {
            OverviewPlace(model: model, overview: overview)
        } else {
            StageTabs(model: model)
            HStack {
                PlaybackChips(model: model, menu: $menu)
            }
        }
        TempoControl(model: model)
            // A finger on the tempo must not reach the button below.
            .padding(.bottom, Theme.spacing)
        HStack(spacing: Theme.spacing) {
            TransportButtons(model: model)
            if let overview: OverviewModel = model.overview {
                OverviewLoopButton(model: model, overview: overview, isWide: false)
            }
            if model.overview == nil {
                StepButton(model: model, isWide: false)
            }
        }
    }

    /// The notes with the song line above them, or the whole song.
    @ViewBuilder private var stage: some View {
        SoundHint(app: app) { menu = .sync }
        if let overview: OverviewModel = model.overview {
            OverviewStage(model: model, overview: overview)
        } else {
            SongRibbon(model: model)
            NotesStage(model: model)
        }
    }
}
