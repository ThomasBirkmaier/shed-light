import Testing

@testable import PracticeCore

/// Checks how the marking, the sections and the whole song take turns.
@Suite
struct StageTests {
    /// Three sections of eight bars; fills lead into the second and the third one.
    private static let sketch: Sketch = .threeSections

    /// A session with the whole of this song.
    private static let whole: PracticeSession = .new(sketch.song)

    /// A session that repeats bars 7 to 9.
    private static let marked: PracticeSession = whole.after(.loopBars(6..<9))

    @Test("[SR-e29998/AK-mxy3] goes from the marking to a section around it and back")
    func thereAndBack() {
        let section = Self.marked.after(.selectSection(0))
        let back = section.after(.releaseLoop)

        #expect(section.stage == .section)
        #expect(section.loopBars == 0..<8)
        #expect(section.marking == Marking(bars: 6..<9, isOn: true))
        #expect(back.stage == .marking)
        #expect(back.round == Self.marked.round)
        #expect(back.position == Self.marked.position)
    }

    @Test("[SR-e29998/AK-d4xd] switches a marking off that lies elsewhere in the song")
    func elsewhere() {
        let session = Self.marked.after(.selectSection(2), .releaseLoop)

        #expect(session.stage == .song)
        #expect(session.loopBars == 0..<24)
        #expect(session.marking == Marking(bars: 6..<9, isOn: false))
    }

    @Test("[SR-e29998/AK-t8xf] leaves a released marking off")
    func releasedMarking() {
        let session = Self.marked.after(.releaseLoop, .selectSection(0))

        #expect(session.marking?.isOn == false)
        #expect(session.after(.releaseLoop).stage == .song)
    }

    @Test(
        "[SR-e29998/AK-y199] plays the whole song from the bar to which the drummer goes",
        arguments: [[], [.selectSection(0)], [.selectSection(2)]] as [[PracticeAction]]
    )
    func goTo(actions: [PracticeAction]) {
        let start = Self.sketch.start(ofBar: 11)
        let session = actions.reduce(Self.marked) { session, action in session.after(action) }
            .after(.goTo(start))

        #expect(session.stage == .song)
        #expect(session.position == start)
        #expect(session.marking == Marking(bars: 6..<9, isOn: false))
        #expect(session.after(.releaseLoop) == session)
    }

    @Test("[SR-e29998/AK-jjyc] repeats a section without the bar behind its last fill")
    func exactSection() {
        let session = Self.whole.after(.selectSection(0))

        #expect(session.loopBars == 0..<8)
        #expect(session.nextRound?.ranges == [.zero..<Self.sketch.start(ofBar: 8)])
    }

    @Test(
        "[SR-e29998/AK-rgys] keeps the whole song if there is no loop",
        arguments: [.moveMarking(2..<4), .releaseLoop, .selectSection(3), .selectSection(-1)]
            as [PracticeAction]
    )
    func nothingToRepeat(action: PracticeAction) {
        #expect(Self.whole.after(action) == Self.whole)
        #expect(Self.whole.marking == nil)
    }

    // MARK: Next and previous

    @Test("[SR-07c14e/AK-ym72] goes to other sections up to the last one")
    func skipSections() {
        let section = Self.whole.after(.selectSection(0))

        #expect([1, 2, 3, -1].map { count in section.after(.skip(count)).sectionIndex } == [1, 2, 2, 0])
        #expect([1, 2, 3, -1].map { count in Self.whole.after(.skip(count)).sectionIndex } == [1, 2, 2, 0])
        #expect(Self.whole.after(.skip(1)).position == Self.sketch.start(ofBar: 8))
        #expect(Self.whole.after(.skip(.max), .skip(.min)).position == .zero)

        let bar20 = Self.sketch.start(ofBar: 19)
        var session = Self.whole.after(.togglePlayback, .reach(bar20))
        #expect(session.handle(.skip(1)) == .nothing)
        #expect(session.position == bar20)
    }

    @Test(
        "[SR-07c14e/AK-y6nt] goes back to the start of the section first, unless its first bar plays",
        arguments: [(8, 0, 0), (8, 3, 0), (9, 0, 8), (9, 3, 8)])
    func skipBack(bar: Int, beat: Int, start: Int) {
        let place = Self.sketch.start(ofBar: bar).advanced(by: beat * Position.ticksPerQuarter)
        let session = Self.whole.after(.togglePlayback, .reach(place), .skip(-1))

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
        #expect(session.marking == Marking(bars: bars, isOn: true))
    }
}
