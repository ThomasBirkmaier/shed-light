import SwiftUI

/// The entry point of the app.
@main
struct ShedLoopApp: App {
    var body: some Scene {
        WindowGroup {
            StartScreen(build: InstalledBuild(bundle: .main))
        }
    }
}
