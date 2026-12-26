import CoreFoundation

/// The value that a finger changes, for the drummer who does not see it below the finger.
struct Bubble: Equatable {
    /// The value.
    let value: String
    /// What the value is.
    let name: String
    /// How large the value is compared to the largest one, from 0 to 1.
    let share: Double
    /// The place of the finger in the window of the app.
    let point: CGPoint
}
