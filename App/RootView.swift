import SwiftUI

/// The whole screen of the app: the library, and over it the song or, until the song is ready, the name of the app.
///
/// The notes are like the last page of the library: they come from the right and go back there.
struct RootView: View {
    /// How long the notes need to come over the library and to go away again, in seconds.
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

    /// How the notes move, or nothing if the drummer wants less motion; they go on as fast as a finger moved them.
    private var slide: Animation? {
        hasLessMotion
            ? nil
            : .interpolatingSpring(duration: Self.slideTime, bounce: 0, initialVelocity: app.slide.speed)
    }

    var body: some View {
        GeometryReader { screen in
            let width: CGFloat =
                screen.size.width + screen.safeAreaInsets.leading + screen.safeAreaInsets.trailing
            LibraryScreen(app: app)
                .accessibilityHidden(!app.isLibraryOpen)
            // The page itself cannot tell what room the system leaves: that changes as soon as the page moves.
            let hasIsland: Bool = IslandGeometry.hasIsland(in: screen.safeAreaInsets.leading)
            ZStack {
                song(hasIsland: hasIsland)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            // The keyboard of the library must not press the notes together, which are out of view then.
            .ignoresSafeArea(.keyboard)
            .modifier(SlidingNotes(app: app, width: width))
            .accessibilityHidden(app.isLibraryOpen)
        }
        .animation(slide, value: app.isLibraryOpen)
        .background { EdgeFinger(app: app) { slide } }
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
    @ViewBuilder
    private func song(hasIsland: Bool) -> some View {
        if let practice: PracticeModel = app.practice {
            PracticeScreen(app: app, model: practice, hasIsland: hasIsland)
                // Another song gets a screen of its own, so that no view keeps anything of the song before.
                .id(ObjectIdentifier(practice))
                .transition(.identity)
        } else {
            StartScreen(build: InstalledBuild(bundle: .main))
                .transition(.identity)
        }
    }
}
