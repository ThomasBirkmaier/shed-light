import Foundation
import Observation

/// Shows the value that a finger changes, and takes it away a moment after the finger is gone.
@Observable
final class BubbleModel {
    /// How long a value stays after the finger is gone, in seconds.
    static let stay: TimeInterval = 0.65

    /// The value, or nothing if no finger changes one.
    private(set) var bubble: Bubble?

    /// Takes the value away after a moment.
    @ObservationIgnored private var end: Task<Void, Never>?

    /// Shows a value until it is released.
    func show(_ bubble: Bubble) {
        end?.cancel()
        self.bubble = bubble
    }

    /// Takes the value away after a while.
    func release(after stay: TimeInterval) {
        end?.cancel()
        guard bubble != nil else {
            return
        }
        end = Task { [weak self] in
            try? await Task.sleep(for: .seconds(stay))
            if !Task.isCancelled {
                self?.bubble = nil
            }
        }
    }
}
