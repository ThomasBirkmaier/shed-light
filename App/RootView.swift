import SwiftUI

/// The whole screen of the app: the song, or the name of the app until the song is ready.
struct RootView: View {
    /// Keeps the screen on its side, or lets it turn with the iPhone again.
    let keepScreenOnItsSide: (Bool) -> Void

    /// The state of the app.
    @State private var app: AppModel = .init(store: FileStore(folder: .applicationSupportDirectory))
    /// Tells whether the app is on the screen.
    @Environment(\.scenePhase)
    private var scenePhase: ScenePhase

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
        Group {
            if let practice: PracticeModel = app.practice {
                PracticeScreen(app: app, model: practice)
                    // Another song gets a screen of its own, so that no view keeps anything of the song before.
                    .id(ObjectIdentifier(practice))
            } else {
                StartScreen(build: InstalledBuild(bundle: .main))
            }
        }
        .sheet(isPresented: $app.isLibraryOpen) {
            // The list opens at its start again, where nobody would see that a song waits for a new version.
            if app.tray?.replacedSong != nil {
                app.tray = nil
            }
        } content: {
            LibraryScreen(app: app)
        }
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
            switch scenePhase {
            case .active:
                await app.show(CloudFolder.standard)

            case .background:
                await app.followUnseen()

            default:
                break
            }
        }
        .modifier(ProblemAlert(app: app, isCovered: app.isLibraryOpen))
        .preferredColorScheme(colorScheme)
    }
}
