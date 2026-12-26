import Testing

@testable import PracticeCore

/// Checks the step that waits for the end of a round.
@Suite
struct WaitingStepTests {
    private static let song: Song = Sketch.threeSections.song

    /// A session in the loop of the first fill.
    private static let atFirstFill = PracticeSession.new(song).after(.confirm)

    /// Returns a session that plays the section with the given index at 100 percent, with the next step waiting.
    private static func confirmedSection(_ index: Int, of session: PracticeSession) -> PracticeSession {
        session.after(
            .setStage(.section), .selectSection(index), .setTempo(100), .togglePlayback, .confirm
        )
    }

    @Test("[SR-525892/AK-q561] takes the step with the next round while a loop plays")
    func queuedStep() {
        let playing = Self.atFirstFill.after(.togglePlayback, .confirm)

        #expect(playing.queuedStep == .faster(tempo: 75))
        #expect(playing.round.tempo == 70)
        #expect(playing.nextRound?.tempo == 75)
        #expect(playing.after(.finishRound).round.tempo == 75)
        #expect(playing.after(.finishRound).queuedStep == nil)
    }

    @Test("[SR-525892/AK-vx3q] takes the step back at a second press")
    func takenBack() {
        let playing = Self.atFirstFill.after(.togglePlayback, .confirm, .confirm)

        #expect(playing.queuedStep == nil)
        #expect(playing.after(.finishRound).round.tempo == 70)
        #expect(playing.record == Self.atFirstFill.record)
    }

    @Test("[SR-525892/AK-w15f] takes the step at once while nothing plays")
    func stepInSilence() {
        #expect(Self.atFirstFill.after(.confirm).tempo == 75)
        #expect(Self.atFirstFill.after(.confirm).queuedStep == nil)
    }

    @Test("[SR-525892/AK-wx4b] works the waiting step out again when the drummer removes its place")
    func removedPlace() {
        let ids = Self.song.spots.map(\.id)
        let first = Self.confirmedSection(0, of: .new(Self.song))
        let ownPlace = PracticeSession.new(Self.song)
            .after(.selectSpot(ids[0]), .setStage(.riff), .setTempo(100), .confirm)
        let second = Self.confirmedSection(1, of: ownPlace)

        #expect([first, second].map(\.queuedStep) == [.nextSpot(ids[1]), .nextSpot(ids[1])])
        for playing in [first, second] {
            let next = playing.after(.removeSpot(ids[1]), .finishRound)
            #expect(next.target == (playing.sectionIndex == 0 ? .fill(spot: ids[0]) : .song))
            #expect(next.record.best(for: playing.target) == 100)
            #expect(next.round.tempo == next.tempo)
        }
    }

    @Test("[SR-525892/AK-wx4b] works the waiting step out again when its section goes")
    func removedSection() {
        let playing = Self.confirmedSection(2, of: .withoutPlaces(sections: 4))
        let next = playing.after(.removeSectionStart(3), .finishRound)

        #expect(playing.queuedStep == .nextSection(3))
        #expect(next.section.name == "Part 0")
        #expect(next.round.ranges == [next.section.range])
        #expect(next.record.best(for: playing.target) == 100)
    }

    @Test("[SR-525892/AK-y5jg] keeps the waiting step if a change of the song leaves its place")
    func keptPlace() {
        let groove = Sketch.groove
        let half = [groove, groove, groove, Sketch.fill]
        let sketch = Sketch(
            bars: half + [groove, groove, groove, Sketch.otherFill] + Sketch.phrase + Sketch.plainPhrase,
            markers: [0: "Verse", 8: "Chorus", 16: "End"]
        )
        let ids = sketch.song.spots.map(\.id)
        let playing = Self.confirmedSection(0, of: .new(sketch.song)).after(.reach(sketch.start(ofBar: 7)))
        let renamed = PracticeAction.addSectionStart(sketch.start(ofBar: 16), name: "Outro")
        let divided = PracticeAction.addSectionStart(sketch.start(ofBar: 6), name: "Bridge")

        #expect(playing.queuedStep == .nextSpot(ids[1]))
        for change in [renamed, divided, .removeSpot(ids[0])] {
            let changed = playing.after(change)
            #expect(changed.target == playing.target)
            #expect(changed.after(.finishRound).target == .fill(spot: ids[1]))
            #expect(changed.after(.finishRound).record.best(for: playing.target) == 100)
        }
    }

    @Test("[SR-525892/AK-y5jg] keeps the waiting step if a change of the song leaves its section")
    func keptSection() {
        let playing = Self.confirmedSection(1, of: .withoutPlaces(sections: 4))
        let joined = playing.after(.removeSectionStart(3), .finishRound)
        let middle = playing.song.practiceBars[12].range.lowerBound
        let divided = playing.after(.addSectionStart(middle, name: "Half"))

        #expect(playing.queuedStep == .nextSection(2))
        #expect(joined.section.name == "Part 2")
        #expect(divided.section.range.length < playing.section.range.length)
        #expect(divided.after(.finishRound).section.name == "Part 2")
    }
}
