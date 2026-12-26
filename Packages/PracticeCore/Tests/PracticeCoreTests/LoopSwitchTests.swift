import Testing

@testable import PracticeCore

/// Checks what a touch above the notes releases or brings back.
@Suite
struct LoopSwitchTests {
    /// Three sections of eight bars.
    private static let sketch: Sketch = .threeSections

    /// A session with the whole of this song.
    private static let whole: PracticeSession = .new(sketch.song)

    /// A session that repeats bars 7 to 9 and plays bar 8.
    private static let playing: PracticeSession = whole.after(
        .loopBars(6..<9),
        .togglePlayback,
        .reach(sketch.start(ofBar: 7).advanced(by: 100))
    )

    /// Returns a touch within the bar with the given index.
    private static func touch(_ bar: Int) -> PracticeAction {
        .toggleLoop(sketch.start(ofBar: bar).advanced(by: 20_000))
    }

    @Test("[SR-f96a21/AK-jn31] releases the marking and brings it back", arguments: [0, 7, 20])
    func marking(bar: Int) {
        var session = Self.playing
        let release = session.handle(Self.touch(bar))
        let released = session
        let back = session.handle(Self.touch(bar))

        #expect([release, back] == [.move, .move])
        #expect(released.stage == .song)
        #expect(released.position == Self.playing.position)
        #expect(released.marking == Marking(bars: 6..<9, isOn: false))
        #expect(session.stage == .marking)
        #expect(session.position == Self.playing.position)
        #expect(session.round.ranges == Self.playing.round.ranges)
    }

    @Test(
        "[SR-f96a21/AK-r61g] goes from a section to the marking, or releases the section",
        arguments: [(0, [2: .marking, 20: .marking]), (2, [2: .song, 7: .marking, 20: .song])]
            as [(Int, [Int: PracticeStage])]
    )
    func section(index: Int, stages: [Int: PracticeStage]) {
        let section = Self.playing.after(.selectSection(index))
        for (bar, stage) in stages {
            let session = section.after(Self.touch(bar))

            #expect(section.stage == .section)
            #expect(session.stage == stage)
            #expect(session.marking == Marking(bars: 6..<9, isOn: stage == .marking))
            #expect(Self.whole.after(.selectSection(index), Self.touch(bar)).stage == .song)
        }
    }

    @Test(
        "[SR-f96a21/AK-dfnx] brings back the marking at the touched place, else what repeated last",
        arguments: [
            (.selectSection(0), [2: .marking, 20: .marking]),
            (.selectSection(2), [2: .section, 7: .marking, 20: .section])
        ] as [(PracticeAction, [Int: PracticeStage])]
    )
    func last(choice: PracticeAction, stages: [Int: PracticeStage]) {
        for away in [.releaseLoop, .goTo(.zero)] as [PracticeAction] {
            let released = Self.whole.after(.loopBars(6..<9), .releaseLoop, choice, away)
            for (bar, stage) in stages {
                let session = released.after(Self.touch(bar))

                #expect(released.stage == .song)
                #expect(session.stage == stage)
                #expect(session.loopBars == (stage == .marking ? 6..<9 : 16..<24))
                #expect(session.marking?.isOn == (stage == .marking))
            }
        }
    }

    @Test("[SR-f96a21/AK-pwsd] goes to the touched bar if nothing repeated yet")
    func nothing() {
        let session = Self.whole.after(Self.touch(11))

        #expect(session.stage == .song)
        #expect(session.position == Self.sketch.start(ofBar: 11))
    }

    @Test("[SR-f96a21/AK-nqgc] tells which section a touch would bring back")
    func restingSection() {
        let marked = Self.whole.after(.loopBars(6..<9))
        let section = Self.whole.after(.selectSection(1))

        #expect(Self.whole.restingSection == nil)
        #expect(section.restingSection == nil)
        #expect(section.after(.releaseLoop).restingSection == 8..<16)
        #expect(marked.after(.selectSection(0), .goTo(.zero)).restingSection == nil)
        #expect(marked.after(.selectSection(2), .releaseLoop).restingSection == 16..<24)
        #expect(section.after(.loopBars(2..<4), .releaseLoop).restingSection == nil)
    }
}
