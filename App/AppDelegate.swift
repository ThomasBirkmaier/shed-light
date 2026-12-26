import UIKit

/// Tells the system in which positions the screen may stand.
final class AppDelegate: NSObject, UIApplicationDelegate {
    /// The positions in which the screen may stand.
    private var orientations: UIInterfaceOrientationMask = .allButUpsideDown

    func application(
        _: UIApplication,
        supportedInterfaceOrientationsFor _: UIWindow?
    ) -> UIInterfaceOrientationMask {
        orientations
    }

    /// Keeps the screen on its side, or lets it turn with the iPhone again.
    func keepScreenOnItsSide(_ isKept: Bool) {
        orientations = isKept ? .landscape : .allButUpsideDown
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
            for window: UIWindow in scene.windows {
                window.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations()
            }
            scene.requestGeometryUpdate(.iOS(interfaceOrientations: orientations))
        }
    }
}
