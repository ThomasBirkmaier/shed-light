import Testing

@testable import PracticeCore

/// Checks that the music goes on when the drummer changes what repeats.
@Suite
struct LoopChangeTests {
    private static let sketch: Sketch = .threeSections

    /// The settings of a drummer who wants to hear a bar of clicks before the music starts.
    private static let settings: PracticeSettings = .changed { settings in settings.countInBars = 1 }

    /// A session that plays the loop of the first fill, from bar 7 to 9, and has come to bar 8.
    private static let playingFill: PracticeSession = .new(sketch.song, settings: settings)
        .after(.setStage(.fill), .togglePlayback, .reach(sketch.start(ofBar: 7)))

    /// Returns the settings with another number of bars before a fill.
    private static func settings(leadBars: Int) -> PracticeSettings {
        var changed = settings
        changed.leadBars = leadBars
        return changed
    }

    @Test(
        "[SR-619df8/AK-bfbh] goes on at its place if this place still repeats",
        arguments: [
            (.setStage(.section), 0..<8), (.setStage(.song), 0..<24),
            (.setSettings(settings(leadBars: 2)), 5..<9)
        ] as [(PracticeAction, Range<Int>)]
    )
    func goesOn(action: PracticeAction, bars: Range<Int>) {
        var session = Self.playingFill
        let effect = session.handle(action)
        let range = Self.sketch.start(ofBar: bars.lowerBound)..<Self.sketch.start(ofBar: bars.upperBound)

        #expect(effect == .move)
        #expect(session.position == Self.playingFill.position)
        #expect(session.round == Round(ranges: [range], tempoRatio: 1, countInBeats: 0))
        #expect(session.after(.finishRound).position == range.lowerBound)
    }

    @Test(
        "[SR-619df8/AK-g5s0] starts the new loop at once if it does not have the place",
        arguments: [
            (.setStage(.fill), 6), (.selectSection(0), 0), (.loopBars(2..<4), 2), (.skip(-1), 8),
            (.goTo(sketch.start(ofBar: 4)), 4)
        ] as [(PracticeAction, Int)]
    )
    func startsAtOnce(action: PracticeAction, bar: Int) {
        var session = PracticeSession.new(Self.sketch.song, settings: Self.settings)
            .after(.togglePlayback, .reach(Self.sketch.start(ofBar: 11)))
        let effect = session.handle(action)

        #expect(effect == .restart)
        #expect(session.position == Self.sketch.start(ofBar: bar))
        #expect(session.round.ranges.first?.lowerBound == session.position)
        #expect(session.round.countInBeats == 0)
    }

    @Test(
        "[SR-619df8/AK-z386] goes on as before if the same bars repeat",
        arguments: [
            .setStage(.fill), .selectSpot(sketch.song.spots[0].id),
            .setSettings(.changed { settings in settings.countInBars = 2 }),
            .addSectionStart(sketch.start(ofBar: 20), name: "Outro")
        ] as [PracticeAction]
    )
    func sameBars(action: PracticeAction) {
        var session = Self.playingFill
        let effect = session.handle(action)

        #expect(effect == .nothing)
        #expect(session.position == Self.playingFill.position)
        #expect(session.round == Self.playingFill.round)
    }

    @Test("[SR-619df8/AK-hbg6] stays at the start of the loop if nothing plays")
    func silentChange() {
        var session = PracticeSession.new(Self.sketch.song).after(.setStage(.fill))
        let effect = session.handle(.setStage(.song))

        #expect(effect == .nothing)
        #expect(session.position == Self.sketch.start(ofBar: 6))
        #expect(session.round.ranges == [Self.sketch.start(ofBar: 6)..<Self.sketch.song.end])
    }
}
