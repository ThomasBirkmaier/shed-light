/// What the app does on its own after four rounds of a loop.
public enum LoopAutomation: String, CaseIterable, Codable, Sendable {
    /// It plays one step faster, up to the original tempo.
    case faster

    /// It goes to the next place or section.
    case next

    /// It keeps playing the loop.
    case off
}
