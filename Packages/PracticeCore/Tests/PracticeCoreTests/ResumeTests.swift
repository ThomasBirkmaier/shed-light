import Testing

@testable import PracticeCore

/// Checks how practising goes on when the song gets new files.
@Suite
struct ResumeTests {
    /// Three sections of eight bars; fills lead into the second and the third one.
    private static let sketch: Sketch = .threeSections

    /// A session with this song.
    private static let session: PracticeSession = .new(sketch.song)

    /// Returns a session with a new version of the song that has other bars.
    private static func version(_ bars: [Sketch.Bar], from old: PracticeSession) -> PracticeSession {
        PracticeSession.new(Sketch(bars: bars).song).resumed(from: old)
    }

    /// Returns how practising goes on with a MIDI file that starts at the given second of the recording.
    private static func resumed(
        _ old: PracticeSession,
        with sketch: Sketch,
        startingAt second: Double
    ) -> PracticeSession {
        let found = AudioAlignment(offset: second, isFound: true, isReliable: true)
        let placement = SongPlacement(of: found, for: sketch.song)
        let song = Song(file: sketch.score, placement: placement, audioDuration: nil, edits: .unchanged)
        var record = old.record
        record.follow(song, after: old.song)
        return PracticeSession(song: song.with(edits: record.edits), record: record, settings: old.settings)
            .resumed(from: old)
    }

    @Test("[SR-6ca7dd/AK-n6p5] keeps the loop and the place in it")
    func keepsLoop() {
        let bar: Position = Self.sketch.start(ofBar: 11)
        let marked = Self.session.after(
            .loopBars(10..<12), .togglePlayback, .reach(bar), .togglePlayback
        )
        let new = Self.version(Self.sketch.bars + Sketch.plainPhrase, from: marked)

        #expect(new.song.practiceBars.count > marked.song.practiceBars.count)
        #expect(new.stage == .bars)
        #expect(new.loopBars == 10..<12)
        #expect(new.position == bar)
        #expect(new.after(.togglePlayback).round.start == bar)
    }

    @Test(
        "[SR-6ca7dd/AK-n6p5] keeps what repeats",
        arguments: [.selectSpot(sketch.song.spots[1].id), .selectSection(2), .goTo(sketch.start(ofBar: 5))]
            as [PracticeAction]
    )
    func keepsStage(action: PracticeAction) {
        let old = Self.session.after(.loopBars(1..<3), .setStage(.song), action)

        #expect(PracticeSession.new(Self.sketch.song).resumed(from: old) == old)
    }

    @Test("[SR-6ca7dd/AK-jntj] goes on with the whole song if the bars or the fill are gone")
    func losesLoop() {
        let marked = Self.version(Sketch.plainPhrase, from: Self.session.after(.loopBars(10..<12)))
        #expect(marked.stage == .song)
        #expect(marked.ownBars == nil)

        let fill = Self.session.after(.selectSpot(Self.sketch.song.spots[1].id))
        let plain = Self.version(Sketch.plainPhrase + Sketch.plainPhrase + Sketch.plainPhrase, from: fill)
        #expect(plain.stage == .song)
        #expect(plain.position == fill.position)

        let end = Self.session.after(.goTo(Self.sketch.start(ofBar: 20)))
        let short = Self.version(Sketch.plainPhrase, from: end)
        #expect(short.position == short.song.end)
    }

    @Test("[SR-6ca7dd/AK-n6p5] moves the loop with the strokes in a recording with more bars")
    func movesLoopWithStrokes() {
        let bar: Position = Self.sketch.start(ofBar: 11)
        let marked = Self.session.after(.loopBars(10..<12), .togglePlayback, .reach(bar), .togglePlayback)
        let new = Self.resumed(marked, with: Self.sketch, startingAt: 4)

        #expect(new.loopBars == 12..<14)
        #expect(new.position == Self.sketch.start(ofBar: 13))

        let fill = Self.session.after(.selectSpot(Self.sketch.song.spots[1].id))
        let moved = Self.resumed(fill, with: Self.sketch, startingAt: 4)
        #expect(moved.stage == .fill)
        #expect(moved.spotIndex == 1)
        #expect(moved.section.name == fill.section.name)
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

        let fill = Self.resumed(
            old.after(.selectSpot(old.song.spots[1].id)), with: slower, startingAt: start
        )
        #expect(fill.stage == .fill)
        #expect(fill.spotIndex == 1)
    }
}
