import PracticeCore

/// A step by which a button shifts the notes against the recording.
enum ShiftStep: CaseIterable {
    case bar
    case beat
    case moment

    /// The number of milliseconds of the smallest step.
    private static let milliseconds: Int = 5

    /// The words beside the buttons.
    var name: String {
        switch self {
        case .bar:
            "Bar"

        case .beat:
            "Beat"

        case .moment:
            "\(Self.milliseconds) ms"
        }
    }

    /// Returns the shift for a number of steps; a negative one brings the notes earlier.
    func shift(_ count: Int) -> StrokeShift {
        switch self {
        case .bar:
            .bars(count)

        case .beat:
            .beats(count)

        case .moment:
            .milliseconds(count * Self.milliseconds)
        }
    }
}
