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
        #expect(session.round.ranges == [range])
        #expect(session.round.start == session.position)
        #expect(session.round.countInBeats == 0)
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
        #expect(session.round.start == session.position)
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

    @Test(
        "[SR-619df8/AK-hbg6] keeps the place if nothing plays and the new loop has it",
        arguments: [
            (.setStage(.song), nil), (.selectSection(0), nil), (.selectSection(1), 8),
            (.selectSpot(sketch.song.spots[0].id), nil), (.selectSpot(sketch.song.spots[1].id), 14),
            (.loopBars(5..<9), nil), (.loopBars(8..<10), 8)
        ] as [(PracticeAction, Int?)]
    )
    func silentChange(action: PracticeAction, bar: Int?) {
        let place = Self.sketch.start(ofBar: 7).advanced(by: 40_000)
        let wanted = bar.map { index in Self.sketch.start(ofBar: index) } ?? place
        let stopped = [
            Self.playingFill.after(.reach(place), .togglePlayback),
            Self.playingFill.after(.goTo(place), .togglePlayback)
        ]
        for before in stopped {
            var session = before
            let effect = session.handle(action)

            #expect(before.position == place)
            #expect(effect == .nothing)
            #expect(session.position == wanted)
        }
    }

    @Test("[SR-619df8/AK-ynfb] waits at the start of a fill if the bars before it change")
    func changeWhileWaiting() {
        let wide = PracticeSettings.changed { settings in settings.leadBars = 3 }
        let place = Self.sketch.start(ofBar: 7).advanced(by: 40_000)
        let waiting = PracticeSession.new(Self.sketch.song).after(.selectSpot(Self.sketch.song.spots[0].id))
        let stopped = waiting.after(.togglePlayback, .reach(place), .togglePlayback)
        let changed = waiting.after(.setSettings(wide))

        #expect(waiting.position == Self.sketch.start(ofBar: 6))
        #expect(changed.position == Self.sketch.start(ofBar: 4))
        #expect(changed.after(.togglePlayback).round.start == changed.position)
        #expect(stopped.after(.setSettings(wide)).position == place)
    }

    @Test("[SR-619df8/AK-k8gj] waits at the start of another fill, also if it has the place")
    func otherFill() {
        let wide = PracticeSettings.changed { settings in settings.leadBars = 8 }
        let place = Self.sketch.start(ofBar: 8).advanced(by: 100)
        let stopped = PracticeSession.new(Self.sketch.song)
            .after(.setSettings(wide), .setStage(.fill), .togglePlayback, .reach(place), .togglePlayback)
        let next = stopped.after(.skip(1))

        #expect(stopped.position == place)
        #expect(next.loopBars == 7..<17)
        #expect(next.position == Self.sketch.start(ofBar: 7))
    }

    @Test("[SR-619df8/AK-vfqn] keeps the place while the drummer changes or switches the marked bars")
    func changedMark() {
        let place = Self.sketch.start(ofBar: 5).advanced(by: 100)
        let waiting = PracticeSession.new(Self.sketch.song).after(.loopBars(4..<8))
        let stopped = waiting.after(.togglePlayback, .reach(place), .togglePlayback)

        #expect(waiting.after(.loopBars(2..<8)).position == Self.sketch.start(ofBar: 2))
        #expect(waiting.after(.loopBars(6..<8)).position == Self.sketch.start(ofBar: 6))
        #expect(stopped.after(.loopBars(3..<9)).position == place)
        #expect(stopped.after(.setStage(.song), .setStage(.bars)) == stopped)
    }
}
