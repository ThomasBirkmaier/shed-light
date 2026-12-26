import Observation

/// Knows on which control a finger lies, so that the app shows its value before the finger moves.
@Observable
final class HeldValueModel {
    /// The value that a finger holds, or nothing if none does.
    private(set) var value: HeldValue?

    /// The part of the sound whose loudness a finger holds, or nothing if none does.
    var part: LevelPart? {
        guard case .level(let part) = value else {
            return nil
        }
        return part
    }

    /// Tells whether a finger holds the loudness of another part.
    func isAnother(_ part: LevelPart) -> Bool { self.part != nil && self.part != part }

    /// Shows a value, unless another finger holds one already.
    func hold(_ value: HeldValue) {
        if self.value == nil {
            self.value = value
        }
    }

    /// Forgets a value after its finger left.
    func release(_ value: HeldValue) {
        if self.value == value {
            self.value = nil
        }
    }
}
