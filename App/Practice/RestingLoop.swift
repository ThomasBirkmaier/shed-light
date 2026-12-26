import PracticeCore

/// A loop of which the drummer let go, so that the song goes on.
///
/// It comes back as it was.
struct RestingLoop: Equatable {
    /// The bars that repeated.
    let range: PositionRange
    /// What makes them repeat again.
    let action: PracticeAction

    /// Describes what a loop repeats, or nothing if the whole song repeats.
    private init?(_ session: PracticeSession) {
        switch session.stage {
        case .bars:
            action = .loopBars(session.loopBars)

        case .fill:
            guard let spot: Spot = session.spot else {
                return nil
            }
            action = .selectSpot(spot.id)

        case .section:
            action = .selectSection(session.sectionIndex)

        case .song:
            return nil
        }
        range = session.loop
    }

    /// Returns the loop that rests after something changed: the last one before the whole song, until another one
    /// repeats or the bars of the song change.
    static func after(_ old: PracticeSession, resting: Self?, now new: PracticeSession) -> Self? {
        guard new.stage == .song, new.song == old.song else {
            return nil
        }
        return old.stage == .song ? resting : Self(old)
    }
}
