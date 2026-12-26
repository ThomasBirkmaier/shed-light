import UIKit

/// An invisible view that tells how the scene around it is turned.
final class SceneWatcher: UIView {
    /// Takes the orientation at the start and after each turn.
    private let turned: (UIInterfaceOrientation) -> Void
    /// Watches the scene, or nothing outside of one.
    private var observation: NSKeyValueObservation?

    /// Creates a view that watches the scene as long as it stands in a window.
    init(turned: @escaping (UIInterfaceOrientation) -> Void) {
        self.turned = turned
        super.init(frame: .zero)
        isUserInteractionEnabled = false
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        nil
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        observation = window?.windowScene?
            .observe(\.effectiveGeometry) { [weak self] _, _ in
                Task { @MainActor in self?.tell() }
            }
        Task { [weak self] in self?.tell() }
    }

    /// Tells the present orientation.
    private func tell() {
        if let scene: UIWindowScene = window?.windowScene {
            turned(scene.effectiveGeometry.interfaceOrientation)
        }
    }
}
