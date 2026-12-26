import Testing

@testable import PracticeCore

/// Checks which bars a loop has.
@Suite
struct LoopTests {
    /// Three sections; a fill leads into the second one and nothing into the third one.
    private static let sketch: Sketch = .threeSections

    /// Returns a session that practises a place.
    private static func practising(
        _ index: Int,
        of song: Song = sketch.song,
        stage: PracticeStage = .fill,
        lead: Int = 1,
        tail: Int = 1
    ) -> PracticeSession {
        let settings = PracticeSettings.changed { settings in
            settings.leadBars = lead
            settings.tailBars = tail
        }
        return PracticeSession.new(song, settings: settings)
            .after(.selectSpot(song.spots[index].id), .setStage(stage))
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

    @Test("[SR-6b413e/AK-p904] plays one bar before and one bar after a place unless told otherwise")
    func standardBars() {
        let song = Self.sketch.song
        let session = PracticeSession.new(song).after(.selectSpot(song.spots[0].id))

        #expect(session.loopBars == 6..<9)
        #expect(session.round.ranges == [Self.sketch.start(ofBar: 6)..<Self.sketch.start(ofBar: 9)])
        #expect(session.round.repeats)
    }

    @Test(
        "[SR-6b413e/AK-q0xh] plays as many bars before and after a place as the drummer chose",
        arguments: [(0, 0, 7..<8), (0, 1, 7..<9), (2, 0, 5..<8), (4, 3, 3..<11)]
    )
    func chosenBars(lead: Int, tail: Int, bars: Range<Int>) {
        #expect(Self.practising(0, lead: lead, tail: tail).loopBars == bars)
    }

    @Test("[SR-6b413e/AK-t6wg] never goes beyond the song")
    func edges() {
        let song = Sketch(bars: [Sketch.fill] + Sketch.plainPhrase).song

        #expect(Self.practising(0, of: song).loopBars == 0..<2)
        #expect(Self.practising(0, of: Sketch(bars: Sketch.phrase).song).loopBars == 6..<8)
        #expect(Self.practising(0, lead: 100, tail: -1).loopBars == 0..<8)
        #expect(PracticeSettings.supportedLeadBars == 0...8)
        #expect(PracticeSettings.supportedTailBars == 0...8)
    }

    @Test("[SR-6b413e/AK-md59] plays one more bar on each side of a change of section")
    func transition() {
        let song = Sketch(bars: Sketch.plainPhrase + Sketch.plainPhrase, markers: [0: "Verse", 8: "Chorus"])
            .song

        #expect(Self.practising(0, of: song).loopBars == 6..<10)
        #expect(Self.practising(0, of: song, lead: 0, tail: 0).loopBars == 7..<9)
    }

    @Test("[SR-e59ded/AK-n12p] plays an added loop without bars before and after it")
    func addedLoop() {
        let bars = Self.sketch.start(ofBar: 2)..<Self.sketch.start(ofBar: 4)
        let session = PracticeSession.new(Self.sketch.song).after(.addLoop(bars))

        #expect(session.stage == .fill)
        #expect(session.loopBars == 2..<4)
        #expect(session.round.ranges == [bars])
    }

    @Test(
        "[SR-8e2ed2/AK-z756] plays the phrase of four bars around a place and two bars after it",
        arguments: [(3, 0..<6), (5, 0..<8), (6, 4..<9), (7, 4..<10), (8, 6..<11), (10, 8..<13)]
    )
    func riff(bar: Int, bars: Range<Int>) {
        let place = Self.sketch.start(ofBar: bar)..<Self.sketch.start(ofBar: bar + 1)
        let session = PracticeSession.new(Self.sketch.song).after(.addLoop(place), .setStage(.riff))

        #expect(session.loopBars == bars)
    }

    @Test("[SR-e98fda/AK-p192] plays a section to the first bar of the next one if a fill leads there")
    func landing() {
        let session = PracticeSession.new(Self.sketch.song).after(.setStage(.section))

        #expect(session.loopBars == 0..<9)
        #expect(session.after(.selectSection(2)).loopBars == 16..<24)
    }

    @Test("[SR-e98fda/AK-n400] ends a section with its last bar if the drummer wants no bar after a place")
    func noLanding() {
        #expect(Self.practising(0, stage: .section, tail: 0).loopBars == 0..<8)
    }

    @Test("[SR-e98fda/AK-ggc4] ends a section with its last bar if no fill leads into the next one")
    func noFill() {
        let song = Sketch(bars: Sketch.plainPhrase + Sketch.phrase, markers: [0: "Verse", 8: "Chorus"]).song

        #expect(PracticeSession.new(song).after(.setStage(.section)).loopBars == 0..<8)
    }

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
