import SwiftUI

/// Lets a finger pull the notes aside from the left edge of the screen.
struct EdgeFinger: UIViewRepresentable {
    /// The state of the app.
    let app: AppModel
    /// How the notes go on after the finger left them.
    let motion: () -> Animation?

    func makeUIView(context _: Context) -> EdgeFingerView {
        EdgeFingerView(app: app)
    }

    func updateUIView(_ view: EdgeFingerView, context _: Context) {
        view.motion = motion
    }
}
