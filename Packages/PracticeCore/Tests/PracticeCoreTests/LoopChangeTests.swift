import Testing

@testable import PracticeCore

/// Checks that the music goes on when the drummer changes what repeats.
@Suite
struct LoopChangeTests {
    private static let sketch: Sketch = .threeSections

    /// The settings of a drummer who wants to hear a bar of clicks before the music starts.
    private static let settings: PracticeSettings = .changed { settings in settings.countInBars = 1 }

    /// A place in the second half of bar 8.
    private static let place: Position = sketch.start(ofBar: 7).advanced(by: 40_000)

    /// A session that plays bars 7 to 9 and has come to this place.
    private static let playing: PracticeSession = .new(sketch.song, settings: settings)
        .after(.loopBars(6..<9), .togglePlayback, .reach(place))

    @Test(
        "[SR-619df8/AK-bfbh] goes on at its place if this place still repeats",
        arguments: [
            (.selectSection(0), 0..<8), (.releaseLoop, 0..<24), (.moveMarking(5..<9), 5..<9),
            (.loopBars(7..<10), 7..<10)
        ] as [(PracticeAction, Range<Int>)]
    )
    func goesOn(action: PracticeAction, bars: Range<Int>) {
        var session = Self.playing
        let effect = session.handle(action)
        let range = Self.sketch.start(ofBar: bars.lowerBound)..<Self.sketch.start(ofBar: bars.upperBound)

        #expect(effect == .move)
        #expect(session.position == Self.playing.position)
        #expect(session.round.ranges == [range])
        #expect(session.round.start == session.position)
        #expect(session.round.countInBeats == 0)
        #expect(session.after(.finishRound).position == range.lowerBound)
    }

    @Test(
        "[SR-619df8/AK-g5s0] starts the new loop at once if it does not have the place",
        arguments: [
            (.selectSection(0), 0), (.loopBars(2..<4), 2), (.skip(-1), 8), (.goTo(sketch.start(ofBar: 4)), 4)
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
            .loopBars(6..<9), .moveMarking(6..<9),
            .setSettings(.changed { settings in settings.countInBars = 2 }),
            .addSectionStart(sketch.start(ofBar: 20), name: "Outro")
        ] as [PracticeAction]
    )
    func sameBars(action: PracticeAction) {
        var session = Self.playing
        let effect = session.handle(action)

        #expect(effect == .nothing)
        #expect(session.position == Self.playing.position)
        #expect(session.round == Self.playing.round)
    }

    @Test(
        "[SR-619df8/AK-hbg6] keeps the place if nothing plays and what repeats now has it",
        arguments: [
            (.releaseLoop, nil), (.selectSection(0), nil), (.selectSection(1), 8),
            (.moveMarking(5..<9), nil), (.moveMarking(8..<10), 8)
        ] as [(PracticeAction, Int?)]
    )
    func silentChange(action: PracticeAction, bar: Int?) {
        let wanted = bar.map { index in Self.sketch.start(ofBar: index) } ?? Self.place
        let stopped = Self.playing.after(.togglePlayback)
        for before in [stopped, stopped.after(.releaseLoop)] {
            var session = before
            let effect = session.handle(action)

            #expect(before.position == Self.place)
            #expect(effect == .nothing)
            #expect(session.position == wanted)
        }
    }

    @Test("[SR-619df8/AK-k8gj] waits at the start of newly marked bars")
    func newMark() {
        let stopped = Self.playing.after(.togglePlayback)

        for session in [stopped, stopped.after(.releaseLoop), stopped.after(.selectSection(0))] {
            #expect(session.position == Self.place)
            #expect(session.after(.loopBars(6..<10)).position == Self.sketch.start(ofBar: 6))
        }
    }

    @Test("[SR-619df8/AK-vfqn] keeps the place while the drummer moves the ends of the marking")
    func movedEnds() {
        let bar13 = Self.sketch.start(ofBar: 12).advanced(by: 100)
        let waiting = PracticeSession.new(Self.sketch.song).after(.loopBars(8..<16))
        let stopped = waiting.after(.togglePlayback, .reach(bar13), .togglePlayback)

        #expect(waiting.position == Self.sketch.start(ofBar: 8))
        #expect(waiting.after(.moveMarking(6..<16)).position == Self.sketch.start(ofBar: 6))
        #expect(waiting.after(.moveMarking(10..<16)).position == Self.sketch.start(ofBar: 10))
        #expect(stopped.after(.moveMarking(7..<17)).position == bar13)
        #expect(stopped.after(.moveMarking(14..<17)).position == Self.sketch.start(ofBar: 14))
    }
}
