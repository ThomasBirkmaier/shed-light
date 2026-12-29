import Testing

@testable import PracticeCore

/// Checks how the drummer moves the strokes of a song against its recording.
@Suite
struct StrokeShiftTests {
    private static let sketch: Sketch = .fastSections

    private static let start: PracticeSession = .new(sketch.song)

    @Test("[SR-ce4c4b/AK-d987] moves the strokes by bars")
    func byBars() {
        let later = Self.start.after(.moveStrokes(.bars(3)))
        let earlier = later.after(.moveStrokes(.bars(-1)))

        #expect(later.song.firstStrokeBar == 3)
        #expect(earlier.song.firstStrokeBar == 2)
        #expect(later.song.placement.audioOffset == 0)
        #expect(earlier.song.placement.audioOffset == 0)
        #expect(earlier.after(.moveStrokes(.bars(-2))).song.score == Self.sketch.score)
    }

    @Test("[SR-ce4c4b/AK-xy4s] moves the strokes by a beat")
    func byBeats() {
        let session = Self.start.after(.moveStrokes(.beats(1)))

        #expect(session.song.firstStrokeBar == 1)
        #expect(session.song.placement.audioOffset == -1.125)
    }

    @Test("[SR-ce4c4b/AK-wyrz] moves the strokes by milliseconds while a loop plays")
    func byMilliseconds() {
        let playing = Self.start.after(
            .loopBars(4..<6), .togglePlayback, .reach(Self.sketch.start(ofBar: 5))
        )
        var session = playing
        let effect = session.handle(.moveStrokes(.milliseconds(10)))

        let later = Self.start.after(.moveStrokes(.bars(1)), .moveStrokes(.milliseconds(145)))

        #expect(effect == .nothing)
        #expect(later.song.firstStrokeBar == 1)
        #expect(later.after(.moveStrokes(.milliseconds(10))).song.firstStrokeBar == 1)
        #expect(session.song.placement.audioOffset == 0.01)
        #expect(session.song.score == playing.song.score)
        #expect(session.position == playing.position)
        #expect(session.round == playing.round)
        #expect(session.isPlaying)
    }

    @Test("[SR-ce4c4b/AK-m6v9] moves what the drummer changed with the strokes")
    func editsMove() {
        let changed = Self.start.after(
            .addSectionStart(Self.sketch.start(ofBar: 4), name: "Quiet"),
            .removeSectionStart(3),
            .loopBars(5..<7)
        )
        let moved = changed.after(.moveStrokes(.bars(2)))

        #expect(moved.song.sections.map(\.name) == [nil, "Verse", "Quiet", "Chorus"])
        #expect(moved.song.sections.map(\.bars) == [0..<2, 2..<6, 6..<10, 10..<26])
        #expect(moved.marking?.bars == 7..<9)
        #expect(moved.section.name == "Quiet")
        #expect(moved.after(.moveStrokes(.bars(-2))).record.edits == changed.record.edits)
    }

    @Test("[SR-ce4c4b/AK-q7tw] leaves a section in the empty bars where it is")
    func introStays() {
        let session = Self.start.after(.moveStrokes(.bars(3)), .addSectionStart(.zero, name: "Intro"))
        let earlier = session.after(.moveStrokes(.bars(-1)))
        let later = earlier.after(.moveStrokes(.bars(1)))

        #expect(session.song.sections.map(\.name) == ["Intro", "Verse", "Chorus", "Verse"])
        #expect(earlier.song.sections.map(\.bars) == [0..<2, 2..<10, 10..<18, 18..<26])
        #expect(earlier.song.sections.first?.name == "Intro")
        #expect(later == session)
    }

    @Test("[SR-ce4c4b/AK-hvdh] keeps marked bars before the first stroke", arguments: [0..<3, 1..<3, 1..<2])
    func emptyBarsStay(bars: Range<Int>) {
        let session = Self.start.after(.moveStrokes(.bars(3)), .loopBars(bars), .moveStrokes(.bars(2)))

        #expect(session.song.firstStrokeBar == 5)
        #expect(session.marking?.bars == bars)
    }

    @Test(
        "[SR-ce4c4b/AK-dgch] forgets loops whose empty bars the song loses",
        arguments: [.loopBars(0..<2), .selectSection(0)] as [PracticeAction]
    )
    func lostBars(choice: PracticeAction) {
        let intro = Self.start.after(.moveStrokes(.bars(3)), choice)
        let earlier = intro.after(.moveStrokes(.bars(-3)))

        #expect(intro.stage != .song)
        #expect(earlier.stage == .song)
        #expect(earlier.marking == nil)
        #expect(earlier.after(.toggleLoop(.zero)).stage == .song)
    }

    @Test(
        "[SR-ce4c4b/AK-mpf6] keeps a section that loses only its empty bars",
        arguments: [[], [.releaseLoop]] as [[PracticeAction]]
    )
    func firstSection(actions: [PracticeAction]) {
        var sketch = Self.sketch
        sketch.markers[0] = nil
        let song = sketch.song
        let session = actions.reduce(PracticeSession.new(song).after(.selectSection(0))) { session, action in
            session.after(action)
        }
        let later = session.after(.moveStrokes(.bars(1)))
        var record = later.record
        record.move(with: song)

        #expect(session.after(.toggleLoop(.zero)).loopBars != session.loopBars)
        #expect(later.after(.moveStrokes(.bars(-1))).record.loops == session.record.loops)
        #expect(record.loops == session.record.loops)
    }

    @Test("[SR-ce4c4b/AK-srd5] goes on at the same second of the recording in the empty bars")
    func introGoesOn() {
        let place = Self.sketch.start(ofBar: 2).advanced(by: 100)
        let before = Self.start.after(
            .moveStrokes(.bars(3)),
            .addSectionStart(Self.sketch.start(ofBar: 1), name: "Riff"),
            .togglePlayback,
            .reach(place)
        )
        var session = before
        let effect = session.handle(.moveStrokes(.beats(1)))
        let back = session.after(.moveStrokes(.beats(-1)))

        #expect(effect == .restart)
        #expect(session.song.firstStrokeBar == 4)
        #expect(session.position == place.advanced(by: 3 * Position.ticksPerQuarter))
        #expect(session.song.sections.map(\.name) == [nil, "Riff", "Verse", "Chorus", "Verse"])
        #expect(session.song.sections[1].bars == 2..<4)
        #expect(back.position == before.position)
        #expect(back.song == before.song)
    }

    @Test(
        "[SR-ce4c4b/AK-ypjp] goes on at the same second of the recording after the last stroke",
        arguments: [.goTo(.zero), .selectSection(2)] as [PracticeAction]
    )
    func endGoesOn(choice: PracticeAction) {
        let song = Song(score: Sketch.threeSections.score, audioDuration: 60, edits: .unchanged)
        let place = song.practiceBars[29].range.lowerBound.advanced(by: 100)
        var session = PracticeSession.new(song).after(choice, .togglePlayback, .reach(place))
        let effect = session.handle(.moveStrokes(.bars(1)))

        #expect(song.practiceBars.count == 30)
        #expect(effect == .restart)
        #expect(session.position == place)
        #expect(session.round.start == place)
    }

    @Test(
        "[SR-ce4c4b/AK-hkyj] goes on at the same stroke, whatever repeats",
        arguments: [
            (.goTo(.zero), 4), (.loopBars(3..<6), 4), (.selectSection(0), 4), (.selectSection(1), 10)
        ] as [(PracticeAction, Int)]
    )
    func placeStays(choice: PracticeAction, bar: Int) {
        let before = Self.start.after(choice, .togglePlayback, .reach(Self.sketch.start(ofBar: bar)))
        var session = before
        let effect = session.handle(.moveStrokes(.bars(2)))
        let bars = before.loopBars

        #expect(effect == .restart)
        #expect(session.isPlaying)
        #expect(session.position == Self.sketch.start(ofBar: bar + 2))
        #expect(session.round.start == session.position)
        #expect(session.section.name == before.section.name)
        #expect(session.stage == before.stage)
        #expect(session.stage == .song || session.loopBars == bars.lowerBound + 2..<bars.upperBound + 2)
    }

    @Test(
        "[SR-ce4c4b/AK-wpmp] plays the last bar to its end although the song loses it",
        arguments: [.goTo(.zero), .selectSection(2)] as [PracticeAction]
    )
    func lastBar(choice: PracticeAction) {
        let song = Song(score: Sketch.threeSections.score, audioDuration: 48.06, edits: .unchanged)
        let place = Sketch.threeSections.start(ofBar: 24).advanced(by: 100)
        let playing = PracticeSession.new(song).after(choice, .togglePlayback, .reach(place))
        var session = playing
        let effect = session.handle(.moveStrokes(.milliseconds(10)))

        #expect(playing.song.practiceBars.count == 25)
        #expect(session.song.practiceBars.count == 24)
        #expect(effect == .nothing)
        #expect(session.isPlaying)
        #expect(session.round == playing.round)
        #expect(session.after(.finishRound).round.ranges.last?.upperBound == session.song.end)
    }

    @Test(
        "[SR-ce4c4b/AK-vpzr] limits the shift",
        arguments: [
            .bars(.max), .bars(.min), .beats(.max), .beats(.min), .milliseconds(.max), .milliseconds(.min)
        ] as [StrokeShift]
    )
    func endlessShift(shift: StrokeShift) {
        var session = Self.start
        for _ in 0..<20 {
            session.perform(.moveStrokes(shift))
        }
        let found = AudioAlignment(offset: 4.6, isFound: true, isReliable: true)
        let later = AudioAlignment(offset: 7.6, isFound: true, isReliable: true)
        let measured = SongPlacement(of: found, for: Self.sketch.song)
        let moved = Self.sketch.song.with(edits: .unchanged, placement: measured).placement
            .moving(shift, in: Self.sketch.score)
        let next = SongPlacement(of: later, for: Self.sketch.song, after: moved)

        #expect(abs(next.start) <= 86_400)
        #expect(abs(next.audioOffset) <= 86_400)
        #expect(abs(session.song.placement.audioOffset) <= 86_400)
        #expect(session.song.placement.audioOffset != 0)
        #expect(session.song.notes.count == Self.sketch.song.notes.count)
    }
}
