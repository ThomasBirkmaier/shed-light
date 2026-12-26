import PracticeCore

/// A finger on the line above the notes that pulls an end of a loop or marks new bars.
struct MarkPull {
    /// The way of the end.
    var pull: LoopPull
    /// Tells whether the finger moves the bars that the drummer marked before; else its bars become the marked ones.
    let movesMarking: Bool

    /// What makes the bars repeat.
    var action: PracticeAction { movesMarking ? .moveMarking(pull.marked) : .loopBars(pull.marked) }
}
