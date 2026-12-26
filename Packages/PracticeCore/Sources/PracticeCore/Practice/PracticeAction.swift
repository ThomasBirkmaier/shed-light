/// Something that happens while practising.
public enum PracticeAction: Hashable, Sendable {
    /// The drummer wants to practise the bars that the stretch touches.
    case addLoop(PositionRange)

    /// The drummer starts a section at the nearest bar line, or renames the one that starts there.
    case addSectionStart(Position, name: String)

    /// The drummer presses the button for the next step.
    case confirm

    /// The player has finished a round and has started the next one.
    case finishRound

    /// The drummer goes to a place of the whole song.
    case goTo(Position)

    /// The player has reached a place.
    case reach(Position)

    /// The drummer joins the section with this index to the one before.
    case removeSectionStart(Int)

    /// The drummer takes a place out of the list.
    case removeSpot(SpotID)

    /// The drummer moves the start or the end of an own loop; the new bars take the place of the old ones.
    case replaceLoop(SpotID, with: PositionRange)

    /// The drummer brings back all fills and transitions.
    case restoreSpots

    /// The drummer chooses the section with this index.
    case selectSection(Int)

    /// The drummer chooses a place of the list.
    case selectSpot(SpotID)

    /// The drummer changes the settings.
    case setSettings(PracticeSettings)

    /// The drummer wants to practise more or less of the song at once.
    case setStage(PracticeStage)

    /// The drummer chooses a tempo in percent.
    case setTempo(Int)

    /// The drummer goes this number of places or sections forward, or back if it is negative.
    case skip(Int)

    /// The drummer goes this number of tempo steps up, or down if it is negative.
    case stepTempo(Int)

    /// The drummer starts or stops the player.
    case togglePlayback
}
