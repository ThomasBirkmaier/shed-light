import Testing

@testable import PracticeCore

/// Checks which fill the app offers while more than a fill plays.
@Suite
struct OfferedFillTests {
    /// Three sections of eight bars; fills lead into the second and the third one.
    private static let sketch: Sketch = .threeSections

    /// A session that plays the whole of this song.
    private static let playing: PracticeSession = .new(sketch.song).after(.togglePlayback)

    /// The session after the player has reached the start of the bar with the given index.
    private static func reached(_ bar: Int) -> PracticeAction { .reach(sketch.start(ofBar: bar)) }

    @Test(
        "[SR-132622/AK-v5yn] follows the music from one bar before each fill",
        arguments: [(57, 1), (58, 2)])
    func followsMusic(quarter: Int, number: Int) {
        let session = Self.playing.after(.reach(Position(ticks: quarter * Position.ticksPerQuarter)))

        #expect(session.spot?.number == number)
        #expect(session.sectionIndex == 1)
    }

    @Test(
        "[SR-132622/AK-fsy4] offers only the fills of what repeats",
        arguments: [.selectSection(1), .loopBars(12..<16)] as [PracticeAction])
    func ownFills(action: PracticeAction) {
        let session = Self.playing.after(Self.reached(8), action)

        #expect(session.spot?.number == 2)
        #expect(session.after(Self.reached(12)).spot?.number == 2)
        #expect(Self.playing.after(Self.reached(8)).spot?.number == 1)
    }

    @Test("[SR-132622/AK-n872] still offers the last fill of a round after the round")
    func afterRound() {
        let section = Sketch(bars: Sketch.phrase + Sketch.otherPhrase)
        let session = PracticeSession.new(section.song)
        for action in [.selectSection(0), .loopBars(4..<16)] as [PracticeAction] {
            let atFill = session.after(action, .togglePlayback, .reach(section.start(ofBar: 15)))
            let nextRound = atFill.after(.finishRound)

            #expect(atFill.spot?.number == 2)
            #expect(nextRound.spot?.number == 2)
            #expect(nextRound.after(.setStage(.fill)).loopBars == 14..<16)
            #expect(nextRound.after(.reach(section.start(ofBar: 7))).spot?.number == 1)
            #expect(atFill.after(.togglePlayback).spot?.number == 2)
        }
    }

    @Test(
        "[SR-132622/AK-vcs8] offers the last fill of the song until the first one is near",
        arguments: [.off, .song] as [Repetition])
    func afterSong(repetition: Repetition) {
        let settings = PracticeSettings.changed { settings in settings.repetition = repetition }
        let over = Self.playing.after(.setSettings(settings), Self.reached(23), .finishRound)
        let again = over.isPlaying ? over : over.after(.togglePlayback)

        #expect(over.position == .zero)
        #expect(over.spot?.number == 2)
        #expect(again.after(Self.reached(6)).spot?.number == 2)
        #expect(again.after(Self.reached(7)).spot?.number == 1)
    }

    @Test(
        "[SR-132622/AK-nznh] comes back to the same fill",
        arguments: [.section, .song] as [PracticeStage], [0, 1, 2])
    func sameFill(stage: PracticeStage, leadBars: Int) {
        let settings = PracticeSettings.changed { settings in settings.leadBars = leadBars }
        let silent = PracticeSession.new(Self.sketch.song, settings: settings)
            .after(.selectSpot(Self.sketch.song.spots[1].id))
        let nextRound = silent.after(.togglePlayback, Self.reached(16), .finishRound)
        for session in [silent, nextRound] {
            let wider = session.after(.setStage(stage))

            #expect(wider.stage == stage)
            #expect(wider.spot?.number == 2)
            #expect(wider.after(.setStage(.fill)).loop == session.loop)
        }
    }

    @Test("[SR-132622/AK-znrj] offers the last fill before a place", arguments: [0, 11])
    func afterJump(bar: Int) {
        let session = Self.playing.after(Self.reached(20), .goTo(Self.sketch.start(ofBar: bar)))

        #expect(Self.playing.after(Self.reached(20)).spot?.number == 2)
        #expect(session.spot?.number == 1)
    }
}
