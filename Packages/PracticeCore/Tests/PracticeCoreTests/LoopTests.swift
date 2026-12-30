import Testing

@testable import PracticeCore

/// Checks which bars a loop has.
@Suite
struct LoopTests {
    /// Three sections of eight bars; a fill leads into the second and the third one.
    private static let sketch: Sketch = .threeSections

    @Test("[SR-e59ded/AK-n12p] repeats exactly the marked bars")
    func markedBars() {
        let session = PracticeSession.new(Self.sketch.song).after(.loopBars(2..<4))

        #expect(session.stage == .marking)
        #expect(session.loopBars == 2..<4)
        #expect(session.round.ranges == [Self.sketch.start(ofBar: 2)..<Self.sketch.start(ofBar: 4)])
    }

    @Test(
        "[SR-e59ded/AK-rpyj] keeps the marked bars while something else repeats",
        arguments: [.selectSection(0), .selectSection(2), .releaseLoop, .goTo(.zero)] as [PracticeAction]
    )
    func markedAgain(action: PracticeAction) {
        let session = PracticeSession.new(Self.sketch.song).after(.loopBars(2..<4), action)

        #expect(session.stage != .marking)
        #expect(session.marking?.bars == 2..<4)
    }

    @Test("[SR-2fc49c/AK-n4yk] repeats a released marking when one of its ends moves")
    func movedMark() {
        let released = PracticeSession.new(Self.sketch.song).after(.loopBars(2..<4), .releaseLoop)
        let session = released.after(.moveMarking(2..<6))

        #expect(released.stage == .song)
        #expect(session.stage == .marking)
        #expect(session.loopBars == 2..<6)
        #expect(session.after(.moveMarking(22..<30)).loopBars == 22..<24)
        #expect(session.after(.moveMarking(24..<30)) == session)
    }

    @Test("[SR-e59ded/AK-nd3z] marks only bars that the song has")
    func markedOutside() {
        let session = PracticeSession.new(Self.sketch.song)

        #expect(session.after(.loopBars(22..<30)).loopBars == 22..<24)
        #expect(session.after(.loopBars(24..<30)) == session)
        #expect(session.after(.loopBars(5..<5)) == session)
    }

    @Test("[SR-e59ded/AK-hzmd] keeps the marked strokes if the bars before them are counted in another way")
    func markedAfterEdit() {
        let quarters: [Sketch.Bar] = .init(repeating: Sketch.quarter, count: 4)
        let counted = Sketch(bars: Sketch.plainPhrase + quarters + Sketch.plainPhrase)
        let marked = PracticeSession.new(counted.song).after(.loopBars(10..<12))
        let divided = marked.after(.addSectionStart(counted.start(ofBar: 10), name: "Half"))

        #expect(marked.loop == counted.start(ofBar: 13)..<counted.start(ofBar: 15))
        #expect(divided.marking?.bars == 11..<13)
        #expect(divided.loop == marked.loop)
        #expect(divided.round == marked.round)
    }

    @Test("[SR-e59ded/AK-ddcv] repeats the bars that now hold the marked strokes")
    func markedQuarterBars() {
        let quarters: [Sketch.Bar] = .init(repeating: Sketch.quarter, count: 8)
        let counted = Sketch(bars: Sketch.plainPhrase + quarters + Sketch.plainPhrase)
        let marked = PracticeSession.new(counted.song).after(.loopBars(9..<10))
        let divided = marked.after(.addSectionStart(counted.start(ofBar: 10), name: "Half"))

        #expect(marked.loop == counted.start(ofBar: 12)..<counted.start(ofBar: 16))
        #expect(divided.marking?.bars == 9..<11)
        #expect(divided.loop == counted.start(ofBar: 10)..<counted.start(ofBar: 16))
    }

    // MARK: Rests

    @Test("[SR-b81db7/AK-knp1] plays a section from its first bar, also if no stroke is there")
    func restAtStart() {
        let rests = [Sketch.Bar](repeating: Sketch.rest, count: 8)
        let resting = Sketch(bars: rests + Sketch.phrase + Sketch.phrase, markers: [0: "Intro", 16: "Verse"])
        let session = PracticeSession.new(resting.song).after(.selectSection(0), .startOver)
        let playing = session.after(.reach(resting.start(ofBar: 12)))

        #expect(session.position == .zero)
        #expect(session.round.start == .zero)
        #expect(session.round.ranges == [.zero..<resting.start(ofBar: 16)])
        #expect(playing.after(.startOver).position == .zero)
        #expect(playing.after(.finishRound).position == .zero)
    }

    @Test("[SR-b81db7/AK-zq64] plays the bars without strokes in a section", arguments: [3, 4, 20])
    func restWithin(count: Int) {
        let rests = [Sketch.Bar](repeating: Sketch.rest, count: count)
        let song = Sketch(bars: [Sketch.groove, Sketch.groove] + rests + [Sketch.groove]).song
        let session = PracticeSession.new(song).after(.selectSection(0))

        #expect(session.round.ranges == [song.sections[0].range])
        #expect(session.nextRound?.ranges == session.round.ranges)
    }
}
