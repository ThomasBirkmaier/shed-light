/// What sounds at one output frame.
public struct Position: Hashable, Sendable {
    /// What the engine does.
    public enum State: Hashable, Sendable {
        /// Beats before a round; the position stands where the round starts. The first beat
        /// is 1.
        case countIn(beat: Int, count: Int)
        /// The last round ended and none followed.
        case ended
        /// A round plays.
        case playing
        /// Nothing plays; the position is where the engine stopped.
        case stopped
    }

    /// What the engine does.
    public var state: State
    /// Where in the song.
    public var tick: Double
    /// Where in the song, as time at the original tempo from tick 0.
    public var seconds: Double
    /// The rate at which the song moves; 0 while nothing plays.
    public var rate: Double
    /// The identifier of the round.
    public var roundIdentifier: UInt64
    /// Counts every start of a round, repeats included, since the engine was created.
    public var roundCount: UInt64
    /// The range of the round that plays, from 0.
    public var rangeIndex: Int

    /// Creates a position.
    public init(
        state: State,
        tick: Double,
        seconds: Double,
        rate: Double,
        roundIdentifier: UInt64,
        roundCount: UInt64,
        rangeIndex: Int
    ) {
        self.state = state
        self.tick = tick
        self.seconds = seconds
        self.rate = rate
        self.roundIdentifier = roundIdentifier
        self.roundCount = roundCount
        self.rangeIndex = rangeIndex
    }
}
