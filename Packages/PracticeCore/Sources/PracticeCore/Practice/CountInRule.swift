/// When the app counts in before a round.
public enum CountInRule: String, CaseIterable, Codable, Sendable {
    /// Before every round.
    case everyRound

    /// Never.
    case never

    /// At the start, and before a round that starts in another tempo or time signature than the last one ended.
    ///
    /// A loop without a bar before its place always goes on without a gap.
    case onChange

    /// Only when the drummer starts to play or goes to another place.
    case onStart
}
