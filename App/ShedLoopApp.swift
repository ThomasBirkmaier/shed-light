import SwiftUI

/// The entry point of the app.
@main
struct ShedLoopApp: App {
    /// Tells the system in which positions the screen may stand.
    @UIApplicationDelegateAdaptor private var delegate: AppDelegate

    var body: some Scene {
        WindowGroup {
            RootView(keepScreenOnItsSide: delegate.keepScreenOnItsSide)
        }
    }
}
