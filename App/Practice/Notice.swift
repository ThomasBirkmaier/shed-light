import PracticeCore

/// A short text about what just changed, large enough to read it from the drum kit.
struct Notice: Equatable {
    /// What the drummer looks for first.
    let title: String
    /// What explains it, or nothing if the title says it all.
    let detail: String?

    /// Creates a notice with the given texts.
    init(title: String, detail: String?) {
        self.title = title
        self.detail = detail
    }

    /// Creates the notice for something that happened, or nothing if the screen shows it well enough.
    ///
    /// - Parameters:
    ///   - action: What happened.
    ///   - old: The session before it.
    ///   - new: The session after it.
    init?(of action: PracticeAction, before old: PracticeSession, after new: PracticeSession) {
        let wording: PracticeWording = .init(session: new)
        switch action {
        case .addLoop, .confirm, .finishRound, .replaceLoop, .selectSection, .selectSpot, .setStage, .skip:
            if new.stage != old.stage || (new.stage != .song && new.target != old.target) {
                self.init(title: wording.targetName, detail: wording.targetPlace)
            } else if new.tempo != old.tempo {
                self.init(title: wording.tempo, detail: wording.beatsPerMinute)
            } else if new.stage == .song, action != .finishRound, new.sectionIndex != old.sectionIndex {
                self.init(title: wording.name(of: new.section), detail: nil)
            } else {
                return nil
            }

        case .setTempo, .stepTempo:
            self.init(title: wording.tempo, detail: wording.beatsPerMinute)

        case .addSectionStart, .goTo, .reach, .removeSectionStart, .removeSpot, .restoreSpots, .setSettings,
            .togglePlayback:
            return nil
        }
    }
}
