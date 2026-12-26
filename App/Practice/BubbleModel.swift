import Observation

/// Shows the value that a finger changes, for exactly as long as the finger does it.
@Observable
final class BubbleModel {
    /// The value, or nothing if no finger changes one.
    private(set) var bubble: Bubble?

    /// Shows a value until it is released.
    func show(_ bubble: Bubble) {
        self.bubble = bubble
    }

    /// Takes the value away.
    func release() {
        bubble = nil
    }
}
