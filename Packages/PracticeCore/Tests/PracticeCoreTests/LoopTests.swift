import Testing

@testable import PracticeCore

/// Checks which bars a loop has.
@Suite
struct LoopTests {
    /// Three sections of eight bars; a fill leads into the second and the third one.
    private static let sketch: Sketch = .threeSections

    /// Returns the bars that repeat with the first fill of a song.
    private static func fillBars(of song: Song, lead: Int = 1, tail: Int = 1) -> Range<Int> {
        let settings = PracticeSettings.changed { settings in
            settings.leadBars = lead
            settings.tailBars = tail
        }
        return PracticeSession.new(song, settings: settings).after(.selectSpot(song.spots[0].id)).loopBars
    }

    /// Returns the bars that a section plays with a rest of this length after its second bar.
    private static func playedBars(rest: Int, skipsRests: Bool = true) -> [Range<Int>] {
        let rests = [Sketch.Bar](repeating: Sketch.rest, count: rest)
        let resting = Sketch(bars: [Sketch.groove, Sketch.groove] + rests + [Sketch.groove])
        let settings = PracticeSettings.changed { settings in settings.skipsRests = skipsRests }
        let session = PracticeSession.new(resting.song, settings: settings).after(.setStage(.section))
        return session.round.ranges.map { range in
            let lastBar = resting.song.practiceBarIndex(at: range.upperBound.advanced(by: -1))
            return resting.song.practiceBarIndex(at: range.lowerBound)..<lastBar + 1
        }
    }

    @Test("[SR-6b413e/AK-p904] plays one bar before and one bar after a fill unless told otherwise")
    func standardBars() {
        let song = Self.sketch.song
        let session = PracticeSession.new(song).after(.selectSpot(song.spots[0].id))

        #expect(session.loopBars == 6..<9)
        #expect(session.loop == Self.sketch.start(ofBar: 6)..<Self.sketch.start(ofBar: 9))
        #expect(session.round.ranges == [session.loop])
    }

    @Test(
        "[SR-6b413e/AK-q0xh] plays as many bars before and after a fill as the drummer chose",
        arguments: [(0, 0, 7..<8), (0, 1, 7..<9), (2, 0, 5..<8), (4, 3, 3..<11)]
    )
    func chosenBars(lead: Int, tail: Int, bars: Range<Int>) {
        #expect(Self.fillBars(of: Self.sketch.song, lead: lead, tail: tail) == bars)
    }

    @Test("[SR-6b413e/AK-t6wg] never goes beyond the song")
    func edges() {
        #expect(Self.fillBars(of: Sketch(bars: [Sketch.fill] + Sketch.plainPhrase).song) == 0..<2)
        #expect(Self.fillBars(of: Sketch(bars: Sketch.phrase).song) == 6..<8)
        #expect(Self.fillBars(of: Self.sketch.song, lead: 100, tail: -1) == 0..<8)
        #expect(PracticeSettings.supportedLeadBars == 0...8)
        #expect(PracticeSettings.supportedTailBars == 0...8)
    }

    // MARK: Marked bars

    @Test("[SR-e59ded/AK-n12p] repeats exactly the marked bars")
    func markedBars() {
        let session = PracticeSession.new(Self.sketch.song).after(.loopBars(2..<4))

        #expect(session.stage == .bars)
        #expect(session.loopBars == 2..<4)
        #expect(session.round.ranges == [Self.sketch.start(ofBar: 2)..<Self.sketch.start(ofBar: 4)])
    }

    @Test("[SR-e59ded/AK-rpyj] keeps the marked bars while something else repeats")
    func markedAgain() {
        let session = PracticeSession.new(Self.sketch.song)
            .after(.loopBars(2..<4), .setStage(.section), .setStage(.song))

        #expect(session.ownBars == 2..<4)
        #expect(session.loopBars == 0..<24)
        #expect(session.after(.setStage(.bars)).loopBars == 2..<4)
    }

    @Test(
        "[SR-e59ded/AK-vqkq] forgets the marked bars if the drummer chooses a fill",
        arguments: [.setStage(.fill), .selectSpot(sketch.song.spots[1].id)] as [PracticeAction])
    func markedBeforeFill(action: PracticeAction) {
        let fill = PracticeSession.new(Self.sketch.song).after(.loopBars(2..<4), action)

        #expect(fill.stage == .fill)
        #expect(fill.ownBars == nil)
        #expect(fill.after(.setStage(.bars)) == fill)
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
        #expect(divided.ownBars == 11..<13)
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
        #expect(divided.ownBars == 9..<11)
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
        let session = PracticeSession.new(song).after(.setStage(.section))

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
        let session = PracticeSession.new(song).after(.setStage(.section))

        #expect(session.round.ranges == [song.sections[0].range])
    }

    @Test("[SR-f351a9/AK-s2z7] repeats a section from the end of the rest at its start")
    func repeatedRest() {
        let resting = Sketch(bars: [Sketch.Bar](repeating: Sketch.rest, count: 6) + Sketch.phrase)
        let session = PracticeSession.new(resting.song).after(.setStage(.section), .togglePlayback)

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
