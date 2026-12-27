import PracticeCore
import SwiftUI

/// The screen on which a drummer practices a song: the notes on top, and everything to touch below or beside them.
struct PracticeScreen: View {
    /// The measures of the panel for the click in points unless a comment says otherwise.
    private enum Metrics {
        /// The distance of the panel from the edges of an upright iPhone, and of one on its side.
        static let panelSpace: CGFloat = 10
        static let widePanelSpace: CGFloat = 14
        /// The space beside the panel for the controls at the camera island.
        static let islandSpace: CGFloat = 240
        /// The space below the panel on an upright iPhone, which leaves the levels free.
        static let panelBottom: CGFloat = 76
        /// How long the panel needs to appear, in seconds.
        static let panelTime: TimeInterval = 0.18
    }

    /// The state of the app.
    let app: AppModel
    /// What the drummer practices.
    let model: PracticeModel
    /// Tells whether an iPhone on its side has a camera island.
    let hasIsland: Bool

    /// Tells whether the panel for the click is open.
    @State private var isClickOpen: Bool = false
    /// Tells whether the measurement of the sound is open.
    @State private var isSyncOpen: Bool = false
    /// Tells whether the iPhone lies on its side.
    @Environment(\.verticalSizeClass)
    private var verticalSizeClass: UserInterfaceSizeClass?

    /// Tells whether the iPhone lies on its side.
    private var isWide: Bool { verticalSizeClass == .compact }

    /// Tells whether the display must stay on: a drummer does not touch the iPhone while playing, and with both sticks
    /// in the hands maybe not in a pause either.
    private var staysAwake: Bool {
        model.session.isPlaying || (app.settings.keepsScreenOn && !app.isLibraryOpen)
    }

    var body: some View {
        ZStack {
            Pedal(model: model, isActive: !app.isLibraryOpen)
                .frame(width: 0, height: 0)
            if isWide {
                WidePractice(
                    app: app,
                    model: model,
                    hasIsland: hasIsland,
                    switchClick: switchClick,
                    openSync: openSync
                )
            } else {
                UprightPractice(app: app, model: model, switchClick: switchClick, openSync: openSync)
            }
            if isClickOpen {
                if isWide {
                    let isLeft: Bool = model.island.isLeft
                    clickPanel(at: isLeft ? .bottomLeading : .bottomTrailing, space: Metrics.widePanelSpace)
                        .padding(isLeft ? .leading : .trailing, Metrics.islandSpace - Metrics.widePanelSpace)
                        .ignoresSafeArea()
                } else {
                    clickPanel(at: .bottomTrailing, space: Metrics.panelSpace)
                        .padding(.bottom, Metrics.panelBottom - Metrics.panelSpace)
                }
            }
        }
        .overlay { ValueBubble(model: model.bubble, isWide: isWide) }
        .background(.stage)
        .foregroundStyle(.ink)
        .overlay {
            if app.showsHints {
                HintsOverlay(close: app.closeHints)
            }
        }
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
        .accessibilityAction(.escape) { app.isLibraryOpen = true }
        .onChange(of: app.isLibraryOpen) {
            if app.isLibraryOpen {
                isClickOpen = false
            }
        }
        .onChange(of: isClickOpen) {
            // The panel stands beside the controls to which it belongs.
            model.island.isNeeded = isClickOpen
        }
        .onChange(of: staysAwake, initial: true) {
            UIApplication.shared.isIdleTimerDisabled = staysAwake
        }
        .onChange(of: model.session.isPlaying, initial: true) {
            if model.session.isPlaying, app.showsHints {
                // A pedal can start the song under the gestures.
                app.closeHints()
            }
        }
    }

    /// The settings for the click in a corner of the screen, with some space around them.
    private func clickPanel(at corner: Alignment, space: CGFloat) -> some View {
        ClickPanel(app: app, model: model, isWide: isWide, corner: corner, space: space) {
            isClickOpen = false
        }
    }

    /// Opens the settings for the click, or closes them.
    private func switchClick() {
        isClickOpen.toggle()
    }

    /// Opens the measurement of the sound.
    private func openSync() {
        isSyncOpen = true
    }
}
