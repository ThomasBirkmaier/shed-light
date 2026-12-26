import Testing

@testable import PracticeCore

/// Checks how much of the song repeats, and which fill or section comes next.
@Suite
struct StageTests {
    /// Three sections of eight bars; fills lead into the second and the third one.
    private static let sketch: Sketch = .threeSections

    /// A session with the whole of this song.
    private static let whole: PracticeSession = .new(sketch.song)

    @Test("[SR-2cf450/AK-gz9y] repeats the section around what repeated before")
    func toSection() {
        let atBar12 = Self.whole.after(.goTo(Self.sketch.start(ofBar: 11)))
        let atFill = Self.whole.after(.selectSpot(Self.sketch.song.spots[1].id))
        let atMarkedBars = Self.whole.after(.loopBars(10..<18))

        for session in [atBar12, atFill, atMarkedBars] {
            #expect(session.after(.setStage(.section)).loopBars == 8..<16)
        }
    }

    @Test("[SR-2cf450/AK-z309] repeats a section without the bar behind its last fill", arguments: [0, 1])
    func exactSection(tail: Int) {
        let settings = PracticeSettings.changed { settings in settings.tailBars = tail }
        let session = PracticeSession.new(Self.sketch.song, settings: settings).after(.setStage(.section))

        #expect(session.loopBars == 0..<8)
        #expect(session.nextRound?.ranges == [.zero..<Self.sketch.start(ofBar: 8)])
    }

    @Test("[SR-2cf450/AK-xpbg] repeats the fill that played last, or the one of the section")
    func toFill() {
        let atBar12 = Self.whole.after(.togglePlayback, .reach(Self.sketch.start(ofBar: 11)))
        let inSection = atBar12.after(.setStage(.section))

        #expect(atBar12.after(.setStage(.fill)).loopBars == 6..<9)
        #expect(inSection.after(.setStage(.fill)).loopBars == 14..<17)
    }

    @Test("[SR-2cf450/AK-qrvz] keeps the whole song if it has no fill and no marked bars")
    func nothingToRepeat() {
        let session = PracticeSession.new(Sketch(bars: Sketch.plainPhrase).song)

        #expect(session.after(.setStage(.fill)) == session)
        #expect(session.after(.setStage(.bars)) == session)
        #expect(session.spot == nil)
    }

    // MARK: Offered fill

    @Test(
        "[SR-132622/AK-v5yn] follows the music from one bar before each fill",
        arguments: [(57, 1), (58, 2)])
    func followsMusic(quarter: Int, number: Int) {
        let session = Self.whole
            .after(.togglePlayback, .reach(Position(ticks: quarter * Position.ticksPerQuarter)))

        #expect(session.spot?.number == number)
        #expect(session.sectionIndex == 1)
    }

    @Test("[SR-132622/AK-fsy4] offers only the fills of the section")
    func fillsOfSection() {
        let session = Self.whole.after(.selectSection(1), .togglePlayback)

        #expect(session.spot?.number == 2)
        #expect(session.after(.reach(Self.sketch.start(ofBar: 8))).spot?.number == 2)
    }

    // MARK: Next and previous

    @Test("[SR-07c14e/AK-qz3q] goes on with the first fill after the last one")
    func skipFills() {
        let session = Self.whole.after(.setStage(.fill))

        #expect([1, 2, 3, -1].map { count in session.after(.skip(count)).spot?.number } == [2, 1, 2, 2])
        #expect(session.after(.skip(.max)).stage == .fill)
        #expect(session.after(.skip(.min)).stage == .fill)
    }

    @Test("[SR-07c14e/AK-ym72] goes to other sections up to the last one")
    func skipSections() {
        let section = Self.whole.after(.setStage(.section))

        #expect([1, 2, 3, -1].map { count in section.after(.skip(count)).sectionIndex } == [1, 2, 2, 0])
        #expect([1, 2, 3, -1].map { count in Self.whole.after(.skip(count)).sectionIndex } == [1, 2, 2, 0])
        #expect(Self.whole.after(.skip(1)).position == Self.sketch.start(ofBar: 8))
        #expect(Self.whole.after(.skip(.max), .skip(.min)).position == .zero)
    }

    @Test(
        "[SR-07c14e/AK-y6nt] goes back to the start of the section first, unless its first bar plays",
        arguments: [(8, 0), (9, 8)])
    func skipBack(bar: Int, start: Int) {
        let session = Self.whole.after(.togglePlayback, .reach(Self.sketch.start(ofBar: bar)), .skip(-1))

        #expect(session.stage == .song)
        #expect(session.position == Self.sketch.start(ofBar: start))
    }

    @Test(
        "[SR-07c14e/AK-ygw8] goes as many bars on or back as are marked, up to the ends of the song",
        arguments: [
            (1, 4..<6), (100, 22..<24), (.max, 22..<24), (-1, 0..<2), (-100, 0..<2), (.min, 0..<2)
        ])
    func skipBars(count: Int, bars: Range<Int>) {
        let session = Self.whole.after(.loopBars(2..<4), .skip(count))

        #expect(session.loopBars == bars)
        #expect(session.ownBars == bars)
    }
}
