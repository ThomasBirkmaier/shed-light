import Testing

@testable import PracticeCore

/// Checks which bars a loop has.
@Suite
struct LoopTests {
    /// Three sections of eight bars; a fill leads into the second and the third one.
    private static let sketch: Sketch = .threeSections

    /// Returns the bars that a section plays with a rest of this length after its second bar.
    private static func playedBars(rest: Int, skipsRests: Bool = true) -> [Range<Int>] {
        let rests = [Sketch.Bar](repeating: Sketch.rest, count: rest)
        let resting = Sketch(bars: [Sketch.groove, Sketch.groove] + rests + [Sketch.groove])
        let settings = PracticeSettings.changed { settings in settings.skipsRests = skipsRests }
        let session = PracticeSession.new(resting.song, settings: settings).after(.selectSection(0))
        return session.round.ranges.map { range in
            let lastBar = resting.song.practiceBarIndex(at: range.upperBound.advanced(by: -1))
            return resting.song.practiceBarIndex(at: range.lowerBound)..<lastBar + 1
        }
    }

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

    @Test("[SR-e59ded/AK-psqy] repeats a released marking when one of its ends moves")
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

    @Test("[SR-f351a9/AK-zf9b] keeps only the last bar of a long rest in a section")
    func longRests() {
        #expect(Self.playedBars(rest: 3) == [0..<6])
        #expect(Self.playedBars(rest: 4) == [0..<2, 5..<7])
        #expect(Self.playedBars(rest: 20) == [0..<2, 21..<23])
    }

    @Test("[SR-f351a9/AK-bkxb] keeps the rests if the drummer wants them")
    func keptRests() {
        #expect(Self.playedBars(rest: 20, skipsRests: false) == [0..<23])
    }

    @Test("[SR-f351a9/AK-qkb6] keeps a section without strokes whole")
    func silentSection() {
        let rests = [Sketch.Bar](repeating: Sketch.rest, count: 6)
        let song = Sketch(bars: rests + Sketch.plainPhrase, markers: [0: "Intro", 6: "Verse"]).song
        let session = PracticeSession.new(song).after(.selectSection(0))

        #expect(session.round.ranges == [song.sections[0].range])
    }

    @Test("[SR-f351a9/AK-kzb7] keeps a section without strokes whole if the next one starts a little early")
    func earlyStroke() {
        let rests = [Sketch.Bar](repeating: Sketch.rest, count: 8)
        let song = Sketch(
            bars: rests + Sketch.plainPhrase,
            markers: [0: "Intro", 8: "Verse"],
            delays: [8: -100]
        )
        .song
        let session = PracticeSession.new(song).after(.selectSection(0))

        #expect(session.round.ranges == [song.sections[0].range])
    }

    @Test("[SR-f351a9/AK-s2z7] repeats a section from the end of the rest at its start")
    func repeatedRest() {
        let resting = Sketch(bars: [Sketch.Bar](repeating: Sketch.rest, count: 6) + Sketch.phrase)
        let session = PracticeSession.new(resting.song).after(.selectSection(0), .togglePlayback)

        #expect(session.position == resting.start(ofBar: 5))
        #expect(session.after(.reach(resting.start(ofBar: 9)), .finishRound).position == session.position)
    }

    @Test("[SR-f351a9/AK-c6xh] keeps the rests in the whole song")
    func wholeSong() {
        let rests = [Sketch.Bar](repeating: Sketch.rest, count: 6)
        let song = Sketch(bars: Sketch.plainPhrase + rests + Sketch.plainPhrase).song

        #expect(PracticeSession.new(song).round.ranges == [.zero..<song.end])
    }
}
