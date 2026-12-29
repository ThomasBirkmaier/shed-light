import PracticeCore

/// What a finger shows on the screen before it does something.
struct Preview {
    /// What the finger does.
    enum Kind {
        /// It marks bars, which stay where they are.
        case mark
        /// It moves through the song.
        case scrub
    }

    /// The state of practicing to which the finger would lead.
    let session: PracticeSession
    /// What the finger would do.
    let action: PracticeAction
    /// What the finger does.
    let kind: Kind

    /// Shows what an action would do.
    ///
    /// - Parameters:
    ///   - action: What the finger would do.
    ///   - kind: What the finger does.
    ///   - session: The present state of practicing.
    init(of action: PracticeAction, as kind: Kind, in session: PracticeSession) {
        var next: PracticeSession = session
        _ = next.handle(action)
        self.session = next
        self.action = action
        self.kind = kind
    }
}
