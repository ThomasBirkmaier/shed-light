import Testing

@testable import PracticeCore

/// Checks what happens to the loops and the place of a song when its MIDI file gets another place in the recording.
@Suite
struct NewFileLoopTests {
    /// The difference in seconds between two places that the drummer takes for the same.
    private static let audibleError: Double = 0.07

    private static let sketch: Sketch = .threeSections

    /// The same song behind 4 more bars.
    private static let longer: Sketch = sketch.behind(sketch.bars.suffix(4))

    private static let barLength: Int = TimeSignature.standard.ticksPerBar

    /// Returns the song with a section that repeats and with these marked bars, counted from the section before.
    private static func looped(_ song: Song, marking bars: Range<Int>) -> PracticeSession {
        let index = song.sections.count - 2
        let start = song.sections[index - 1].bars.lowerBound
        return PracticeSession.placed(song)
            .after(.loopBars(start + bars.lowerBound..<start + bars.upperBound), .selectSection(index))
    }

    /// Returns the song after the drummer marked bars, chose a later section and went to a place in it.
    private static func released(_ song: Song) -> PracticeSession {
        let looped = looped(song, marking: 4..<6)
        let place = song.practiceBars[looped.loopBars.lowerBound + 4].range.lowerBound
        return looped.after(.goTo(place.advanced(by: 100)))
    }

    /// Returns the session with a new MIDI file for its song.
    private static func opened(_ session: PracticeSession, with song: Song) -> PracticeSession {
        var record = session.record
        record.follow(song, after: session.song)
        return PracticeSession(song: song, record: record, settings: .standard)
    }

    /// Tells whether the loops and the place of two sessions lie at the same seconds of the recording.
    private static func isSame(_ first: PracticeSession, _ second: PracticeSession) throws -> Bool {
        zip(try seconds(of: first), try seconds(of: second)).allSatisfy { former, later in
            abs(former - later) < audibleError
        }
    }

    /// Returns the seconds of the recording at which the loops start and end and at which the music goes on.
    private static func seconds(of session: PracticeSession) throws -> [Double] {
        let bars = [try #require(session.marking).bars, try #require(session.restingSection)]
        let ranges = bars.compactMap(session.song.range)
        let places = ranges.flatMap { range in [range.lowerBound, range.upperBound] } + [session.position]
        return places.map { place in
            session.song.tempoMap.seconds(at: place) + session.song.placement.audioOffset
        }
    }

    @Test(
        "[SR-258566/AK-xdcn] keeps the loops and the place at their bars of the recording",
        arguments: [(4.1, 2.1), (4.2, 2.14), (1, -1), (0, -2)] as [(Double, Double)]
    )
    func longerFile(oldStart: Double, newStart: Double) throws {
        let old = Self.released(Self.sketch.song(startingAt: oldStart))
        let new = Self.opened(old, with: Sketch.laterSections.song(startingAt: newStart))

        #expect(new.marking?.bars.count == 2)
        #expect(new.restingSection?.count == 8)
        #expect(new.after(.selectSection(new.song.sections.count - 2)).loopBars == new.restingSection)
        #expect(try Self.isSame(old, new))
    }

    @Test(
        "[SR-258566/AK-qg59] keeps the loops and the place whatever comes before the first bar",
        arguments: [
            (sketch.song(startingAt: 2), Sketch.pickedUpSections.song(startingAt: 0.5)),
            (Sketch.pickedUpSections.song(startingAt: 0.5), sketch.song(startingAt: 2)),
            (sketch.song(startingAt: 20), Sketch.slowlyStartedSections.song(startingAt: 0)),
            (Sketch.slowlyStartedSections.song(startingAt: 0), sketch.song(startingAt: 20))
        ] as [(Song, Song)]
    )
    func otherStart(song: Song, later: Song) throws {
        let old = Self.released(song)
        let new = Self.opened(old, with: later)

        #expect(new.marking?.bars.count == 2)
        #expect(new.restingSection?.count == 8)
        #expect(try Self.isSame(old, new))
    }

    @Test(
        "[SR-258566/AK-g0sh] goes on repeating what repeated before",
        arguments: zip(
            [[], [.releaseLoop], [.releaseLoop, .releaseLoop]] as [[PracticeAction]],
            [.section, .marking, .song] as [PracticeStage]
        )
    )
    func stage(actions: [PracticeAction], expected: PracticeStage) {
        let looped = Self.looped(Self.sketch.song(startingAt: 4), marking: 6..<9)
        let old = actions.reduce(looped) { session, action in session.after(action) }
        let new = Self.opened(old, with: Sketch.laterSections.song(startingAt: 2))
        let song = Self.sketch.song(startingAt: 8)
        var record = old.record
        record.move(with: song)
        let moved = PracticeSession(song: song, record: record, settings: .standard)

        #expect(old.stage == expected)
        #expect(new.stage == expected)
        #expect(new.loop == old.loop)
        #expect(moved.stage == expected)
        #expect(moved.loopBars.upperBound == old.loopBars.upperBound + 2)
    }

    @Test(
        "[SR-258566/AK-vdch] repeats the section that now has the start of the chosen one",
        arguments: [(24, 8..<24), (16, 0..<16)]
    )
    func otherSection(count: Int, bars: Range<Int>) {
        let song = Self.sketch.song(startingAt: 0)
        let old = PracticeSession.placed(song).after(.selectSection(2), .releaseLoop)
        var other = Self.sketch
        other.bars.removeLast(other.bars.count - count)
        other.markers[16] = nil
        let new = Self.opened(old, with: other.song(startingAt: 0))

        #expect(new.after(.toggleLoop(.zero)).loopBars == bars)
    }

    @Test(
        "[SR-258566/AK-xbh8] keeps the loops when the song gets another tempo",
        arguments: [110, 130],
        [3, 12]
    )
    func otherTempo(tempo: Int, emptyBars: Double) {
        let old = Self.looped(Self.sketch.song(startingAt: emptyBars * 2), marking: 6..<9)
        var sketch = Self.sketch
        sketch.tempos = [0: tempo]
        let new = Self.opened(old, with: sketch.song(startingAt: emptyBars * 240 / Double(tempo)))

        #expect(new.stage == .section)
        #expect(new.sectionIndex == old.sectionIndex)
        #expect(new.loopBars == old.loopBars)
        #expect(new.marking == old.marking)
        #expect(new.position == old.position)
    }

    @Test("[SR-258566/AK-fcg0] forgets loops that come before the song")
    func lostLoops() {
        let old = PracticeSession.placed(Self.sketch.song(startingAt: -10))
            .after(.loopBars(1..<3), .selectSection(0), .goTo(Self.sketch.start(ofBar: 3)))
        var shorter = Self.sketch
        shorter.bars.removeFirst(6)
        let new = Self.opened(old, with: shorter.song(startingAt: 2))

        #expect(new.marking == nil)
        #expect(new.restingSection == nil)
        #expect(new.position == .zero)
    }

    @Test("[SR-258566/AK-sbpz] keeps the loops and the place at their strokes in the same file")
    func betterPlace() {
        let old = Self.released(Self.sketch.song)
        let song = Self.sketch.song(startingAt: 6)
        var record = old.record
        record.move(with: song)
        let new = PracticeSession(song: song, record: record, settings: .standard)

        #expect(old.marking?.bars == 4..<6)
        #expect(song.firstStrokeBar == 3)
        #expect(new.marking?.bars == 7..<9)
        #expect(new.restingSection == 11..<19)
        #expect(new.position == old.position.advanced(by: song.placement.leadIn))
    }

    @Test("[SR-258566/AK-cfzb] leaves a song at its start")
    func waitingSong() {
        let new = PracticeSession.new(Self.sketch.song)
        let song = Self.sketch.song(startingAt: 6)
        var measured = new.record
        measured.move(with: song)
        let placed = PracticeSession.placed(Self.sketch.song(startingAt: 0))
        let replaced = Self.opened(placed, with: Sketch.laterSections.song(startingAt: -2))

        #expect(PracticeSession(song: song, record: measured, settings: .standard).position == .zero)
        #expect(replaced.position == .zero)
        #expect(new.after(.moveStrokes(.bars(3))).position == .zero)
    }

    @Test(
        "[SR-258566/AK-b4wg] keeps the loops and the place if the song itself gets or loses bars at its start",
        arguments: [(sketch, longer), (longer, sketch)],
        [0, 6]
    )
    func otherIntro(sketches: (Sketch, Sketch), second: Double) {
        let song = sketches.0.song(startingAt: second)
        let chorus = song.sections[song.sections.count - 2].range.lowerBound
        let old = Self.released(song)
            .after(.addSectionStart(chorus.advanced(by: 4 * Self.barLength), name: "Quiet"))
        let new = Self.opened(old, with: sketches.1.song(startingAt: second))
        let distance = Self.barLength * (sketches.1.bars.count - sketches.0.bars.count)

        #expect(new.marking?.bars.count == 2)
        #expect(
            new.record.loops.marking?.range.lowerBound
                == old.record.loops.marking?.range.lowerBound.advanced(by: distance)
        )
        #expect(new.section.name == old.section.name)
        #expect(new.position == old.position.advanced(by: distance))
        #expect(new.song.sections.compactMap(\.name) == old.song.sections.compactMap(\.name))
    }

    @Test(
        "[SR-258566/AK-b4wg] keeps the loops at their bars if many strokes of the song are new",
        arguments: [[], sketch.bars + sketch.bars]
    )
    func otherBeat(ending: [Sketch.Bar]) {
        let old = Self.released(Self.sketch.song(startingAt: 0))
        var sketch = Self.sketch
        sketch.bars = sketch.bars.map { bar in bar == Sketch.groove ? Sketch.otherGroove : bar } + ending
        let new = Self.opened(old, with: sketch.song(startingAt: 0))

        #expect(new.marking?.bars == old.marking?.bars)
        #expect(new.position == old.position)
    }

    @Test("[SR-258566/AK-ns97] keeps the part of a loop that a later start of the song leaves")
    func cutLoop() {
        let old = PracticeSession.placed(Self.sketch.song(startingAt: -10)).after(.loopBars(4..<9))
        var shorter = Self.sketch
        shorter.bars.removeFirst(6)
        let new = Self.opened(old, with: shorter.song(startingAt: 2))

        // Bar 9 is the third one now, behind an empty bar.
        #expect(new.loopBars == 0..<4)
    }
}
