/// Something that happens while practising.
public enum PracticeAction: Hashable, Sendable {
    /// The drummer starts a section at the nearest bar line, or renames the one that starts there.
    case addSectionStart(Position, name: String)

    /// The player has finished a round and has started the next one.
    case finishRound

    /// The drummer goes to a place of the whole song, which releases what repeats.
    case goTo(Position)

    /// The drummer marks the practice bars with these indices to repeat them.
    case loopBars(Range<Int>)

    /// The drummer moves the ends of the marking to these practice bars, which repeats it if it did not.
    case moveMarking(Range<Int>)

    /// The drummer moves the strokes to another place of the recording.
    case moveStrokes(StrokeShift)

    /// The player has reached a place; while it counts in, this is where the round starts.
    case reach(Position)

    /// The drummer releases what repeats; after a section, a marking that is on repeats again.
    case releaseLoop

    /// The drummer joins the section with this index to the one before.
    case removeSectionStart(Int)

    /// The drummer takes a fill out of the list.
    case removeSpot(SpotID)

    /// The drummer brings back all removed fills.
    case restoreSpots

    /// The drummer takes back every shift of the strokes.
    case restoreStrokes

    /// The drummer wants to repeat the section with this index.
    case selectSection(Int)

    /// The drummer chooses a gain for the recordings of the song, or none to leave it to the app.
    case setGain(decibels: Double?)

    /// The drummer changes the settings.
    case setSettings(PracticeSettings)

    /// The drummer chooses a tempo, counted at the place whose tempo the session shows.
    case setTempo(beatsPerMinute: Int)

    /// The drummer goes this number of sections or marked stretches forward, or back if it is negative.
    case skip(Int)

    /// The drummer starts what repeats from its start, whether it plays or not.
    case startOver

    /// The drummer goes this number of tempo steps up, or down if it is negative.
    case stepTempo(Int)

    /// The drummer touches this place of the song to release what repeats, or to bring it back.
    case toggleLoop(Position)

    /// The drummer starts or stops the player.
    case togglePlayback

    /// The drummer changes between the original tempo and the last other one.
    case toggleTempo

    /// Tells whether the player reports what it does, so that the drummer did nothing.
    var isReport: Bool {
        switch self {
        case .finishRound, .reach:
            true

        default:
            false
        }
    }
}
