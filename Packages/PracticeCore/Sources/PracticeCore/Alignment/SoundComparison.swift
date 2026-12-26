/// What a recording has to do with another one of the same song.
public enum SoundComparison: Sendable {
    /// The recordings share no sound, such as the drums and a song without them.
    case different
    /// The other recording is in this one, such as the drums in a song.
    case holdsOther
    /// This recording is in the other one.
    case isInOther
    /// The recordings share sound, but it stays open which one is in the other.
    case overlapping

    /// What the other recording has to do with this one.
    public var reversed: Self {
        switch self {
        case .different:
            .different

        case .holdsOther:
            .isInOther

        case .isInOther:
            .holdsOther

        case .overlapping:
            .overlapping
        }
    }
}
