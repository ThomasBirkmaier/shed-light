import Observation

/// Knows on which control a finger lies and whether the app shows its value.
///
/// A tap shows no value, because the large number would jump there and back for a moment.
@Observable
final class HeldValueModel {
    /// The value that the app shows because a finger holds it, or nothing if none does.
    private(set) var value: HeldValue?
    /// The value on whose control a finger lies, also as long as it can still become a tap.
    @ObservationIgnored private var touched: HeldValue?

    /// Tells whether a finger lies on a control.
    var isTouched: Bool { touched != nil }

    /// The part of the sound whose loudness a finger holds, or nothing if none does.
    var part: LevelPart? {
        guard case .level(let part) = value else {
            return nil
        }
        return part
    }

    /// Tells whether a finger holds the loudness of another part.
    func isAnother(_ part: LevelPart) -> Bool { self.part != nil && self.part != part }

    /// Notes that a finger came down on the control of a value, unless another finger holds one already.
    func touch(_ value: HeldValue) {
        if touched == nil {
            touched = value
        }
    }

    /// Shows the value of a finger that does more than tap.
    func hold(_ value: HeldValue) {
        if touched == value, self.value != value {
            self.value = value
        }
    }

    /// Forgets a value after its finger left.
    func release(_ value: HeldValue) {
        if touched == value {
            touched = nil
            self.value = nil
        }
    }
}
