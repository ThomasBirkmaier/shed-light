import SwiftUI

/// The whole screen of the app: the library, and over it the song or, until the song is ready, the name of the app.
struct RootView: View {
    /// How long the notes need to come up over the library and to go down again, in seconds.
    private static let slideTime: TimeInterval = 0.35

    /// Keeps the screen on its side, or lets it turn with the iPhone again.
    let keepScreenOnItsSide: (Bool) -> Void

    /// The state of the app.
    @State private var app: AppModel = .init(store: FileStore(folder: .applicationSupportDirectory))
    /// Tells whether the app is on the screen.
    @Environment(\.scenePhase)
    private var scenePhase: ScenePhase
    /// Tells whether the drummer wants less motion.
    @Environment(\.accessibilityReduceMotion)
    private var hasLessMotion: Bool

    /// The look of the app, or nothing if the iPhone decides.
    private var colorScheme: ColorScheme? {
        switch app.settings.brightness {
        case .automatic:
            nil

        case .dark:
            .dark

        case .light:
            .light
        }
    }

    var body: some View {
        GeometryReader { screen in
            let height: CGFloat =
                screen.size.height + screen.safeAreaInsets.top + screen.safeAreaInsets.bottom
            LibraryScreen(app: app)
                .accessibilityHidden(!app.isLibraryOpen)
            ZStack {
                song
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            // The keyboard of the library must not press the notes together, which are out of view then.
            .ignoresSafeArea(.keyboard)
            .offset(y: app.isLibraryOpen ? height : 0)
            .accessibilityHidden(app.isLibraryOpen)
        }
        .animation(hasLessMotion ? nil : .snappy(duration: Self.slideTime), value: app.isLibraryOpen)
        .persistentSystemOverlays(app.isLibraryOpen ? .automatic : .hidden)
        .onOpenURL { file in
            Task { await app.receive([file]) }
        }
        .task { await app.start() }
        .task { await app.watchOutput() }
        .task { await app.watchChanges() }
        .task { await app.watchInterruptions() }
        .task { await app.watchLosses() }
        .onChange(of: app.settings.staysOnItsSide) {
            keepScreenOnItsSide(app.settings.staysOnItsSide)
        }
        .task(id: scenePhase) {
            if scenePhase == .background {
                await app.followUnseen()
            }
        }
        .task(id: scenePhase == .active && app.keeper != nil) {
            if scenePhase == .active {
                await app.follow(CloudFolder.standard)
            }
        }
        .modifier(ProblemAlert(app: app))
        .preferredColorScheme(colorScheme)
    }

    /// The notes, or the name of the app until they are ready.
    @ViewBuilder private var song: some View {
        if let practice: PracticeModel = app.practice {
            PracticeScreen(app: app, model: practice)
                // Another song gets a screen of its own, so that no view keeps anything of the song before.
                .id(ObjectIdentifier(practice))
                .transition(.identity)
        } else {
            StartScreen(build: InstalledBuild(bundle: .main))
                .transition(.identity)
        }
    }
}
