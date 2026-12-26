/// The next step on the way to the whole song, which a single button takes.
public enum PracticeStep: Hashable, Sendable {
    /// The tempo works: play the same loop at this one.
    case faster(tempo: Int)

    /// Practise these bars, which just played, as a new loop.
    case loop(PositionRange)

    /// The section works: go to the section with this index.
    case nextSection(Int)

    /// The section works: go to this place, which does not work yet.
    case nextSpot(SpotID)

    /// Practise this place, which just played or comes next.
    case practise(SpotID)

    /// Everything works: play the whole song.
    case song

    /// The place works: practise it with more of the song around it.
    case widen(PracticeStage)

    /// Tells whether the step confirms that the drummer can play the loop at its tempo.
    public var confirmsTempo: Bool {
        switch self {
        case .faster, .nextSection, .nextSpot, .song, .widen:
            true

        case .loop, .practise:
            false
        }
    }
}
