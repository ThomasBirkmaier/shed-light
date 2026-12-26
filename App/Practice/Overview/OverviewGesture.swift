/// What a drummer wants with a touch on the overview.
enum OverviewGesture {
    /// Go to a bar.
    case goTo(bar: Int)

    /// Learn which numbers of bars in a line fit the screen.
    case learnLevels([Int])

    /// Mark bars, or move an end of the marked ones.
    case mark(ClosedRange<Int>, movesEnd: Bool)

    /// Mark a whole section.
    case markSection(Int)

    /// Put a number of bars in a line.
    case zoom(barsPerLine: Int)

    /// Mark the bars between two others, in whichever order the finger met them.
    static func mark(from anchor: Int, to bar: Int, movesEnd: Bool) -> Self {
        .mark(min(anchor, bar)...max(anchor, bar), movesEnd: movesEnd)
    }
}
