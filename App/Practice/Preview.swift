import PracticeCore

/// What a finger shows on the screen before it does something.
struct Preview {
    /// What the finger does.
    enum Kind {
        /// It marks bars, which stay where they are.
        case mark
        /// It shows another place.
        case place
        /// It moves through the song.
        case scrub
    }

    /// The state of practicing to which the finger would lead.
    let session: PracticeSession
    /// What the finger does.
    let kind: Kind
}
