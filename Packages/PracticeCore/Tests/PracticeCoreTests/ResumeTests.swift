import Testing

@testable import PracticeCore

/// Checks how practising goes on when the song gets new files.
@Suite
struct ResumeTests {
    /// Three sections of eight bars.
    private static let sketch: Sketch = .threeSections

    /// A session with this song.
    private static let session: PracticeSession = .new(sketch.song)

    /// Returns how practising goes on with a MIDI file that starts at the given second of the recording.
    private static func resumed(
        _ old: PracticeSession,
        with sketch: Sketch,
        startingAt second: Double
    ) -> PracticeSession {
        let song = sketch.song(startingAt: second)
        var record = old.record
        record.follow(song, after: old.song)
        return PracticeSession(song: song.with(edits: record.edits), record: record, settings: old.settings)
    }

    @Test("[SR-6ca7dd/AK-n6p5] keeps the loops and the place in them")
    func keepsLoops() {
        let bar: Position = Self.sketch.start(ofBar: 11)
        let old = Self.resumed(Self.session, with: Self.sketch, startingAt: 0)
            .after(.loopBars(10..<12), .selectSection(1), .togglePlayback, .reach(bar), .togglePlayback)
        let longer = Sketch(bars: Self.sketch.bars + Sketch.plainPhrase, markers: Self.sketch.markers)
        let new = Self.resumed(old, with: longer, startingAt: 0)

        #expect(new.song.practiceBars.count > old.song.practiceBars.count)
        #expect(new.stage == old.stage)
        #expect(new.loopBars == old.loopBars)
        #expect(new.marking == old.marking)
        #expect(new.restingSection == old.restingSection)
        #expect(new.position == bar)
        #expect(new.after(.togglePlayback).round.start == bar)
    }

    @Test("[SR-6ca7dd/AK-n6p5] moves the loop with the strokes in a recording with more bars")
    func movesLoopWithStrokes() {
        let marked = Self.session.after(.loopBars(10..<12), .goTo(Self.sketch.start(ofBar: 11)))
        let new = Self.resumed(marked, with: Self.sketch, startingAt: 4)

        #expect(new.marking?.bars == 12..<14)
        #expect(new.position == Self.sketch.start(ofBar: 13))
    }

    @Test("[SR-6ca7dd/AK-n6p5] keeps the loop in the recording when a new MIDI file starts earlier")
    func keepsLoopInRecording() {
        let old = Self.resumed(Self.session, with: Self.sketch, startingAt: 4).after(.loopBars(12..<14))
        let longer = Sketch(bars: [Sketch.groove] + Self.sketch.bars)
        let new = Self.resumed(old, with: longer, startingAt: 2)

        #expect(new.song.placement.leadIn < old.song.placement.leadIn)
        #expect(new.loopBars == 12..<14)
    }

    @Test("[SR-6ca7dd/AK-n6p5] keeps the loop at its strokes when the recording has another tempo as well")
    func keepsLoopInOtherTempo() {
        let intro: Double = 6
        let slowTempo: Int = 112
        let old = Self.resumed(Self.session, with: Self.sketch, startingAt: intro)
        let slower = Sketch(bars: Self.sketch.bars, markers: Self.sketch.markers, tempos: [0: slowTempo])
        let start: Double = intro * 120 / Double(slowTempo)

        let marked = Self.resumed(old.after(.loopBars(13..<15)), with: slower, startingAt: start)
        #expect(marked.song.placement.leadIn == old.song.placement.leadIn)
        #expect(marked.loopBars == 13..<15)

        let section = Self.resumed(old.after(.selectSection(2)), with: slower, startingAt: start)
        #expect(section.stage == .section)
        #expect(section.sectionIndex == 2)
    }
}
