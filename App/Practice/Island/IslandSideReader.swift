import SwiftUI

/// Tells at which side of the screen the camera island lies while the iPhone lies on its side.
///
/// Only the orientation of the scene tells it, because the system leaves the same room at both sides.
struct IslandSideReader: UIViewRepresentable {
    /// Takes the side.
    let island: IslandModel

    func makeUIView(context _: Context) -> SceneWatcher {
        SceneWatcher { [island] orientation in
            // The orientation is named after the side where the lower end of the iPhone lies.
            island.isLeft = orientation == .landscapeRight
        }
    }

    func updateUIView(_: SceneWatcher, context _: Context) {
        // The view reads the scene by itself.
    }
}
