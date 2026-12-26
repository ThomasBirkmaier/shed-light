import Testing

@testable import PracticeCore

/// Checks the way from a single fill to the whole song.
@Suite
struct PracticePathTests {
    private static let song: Song = Sketch.threeSections.song

    /// A session in the loop of the first fill.
    private static let atFirstFill = PracticeSession.new(song).after(.confirm)

    /// Returns the step after a section at 100 percent, given the best tempos of some places within their riffs.
    private static func stepAfterSection(_ index: Int, knowing tempos: [Int: Int]) -> PracticeStep {
        var record = SongRecord.new
        for (place, tempo) in tempos {
            record.confirm(tempo, for: .riff(spot: song.spots[place].id))
        }
        return PracticeSession(song: song, record: record, settings: .standard)
            .after(.setStage(.section), .selectSection(index), .setTempo(100))
            .nextStep
    }

    @Test("[SR-233404/AK-xdtw] starts a fill at 70 percent")
    func firstTempoOfFill() {
        #expect(Self.atFirstFill.stage == .fill)
        #expect(Self.atFirstFill.tempo == 70)
        #expect(Self.atFirstFill.round.tempo == 70)
    }

    @Test(
        "[SR-233404/AK-xb99] starts a riff 5 percent below the best tempo of its fill, but at 80 at least",
        arguments: [(70, 80), (90, 85), (100, 95)]
    )
    func firstTempoOfRiff(best: Int, tempo: Int) {
        var record = SongRecord.new
        record.confirm(best, for: .fill(spot: Self.song.spots[0].id))
        let session = PracticeSession(song: Self.song, record: record, settings: .standard)
            .after(.setStage(.riff))

        #expect(session.tempo == tempo)
    }

    @Test("[SR-233404/AK-znfh] starts a section and a transition at 90 percent and the song at 100")
    func otherFirstTempos() {
        let plain = Sketch(bars: Sketch.plainPhrase + Sketch.plainPhrase, markers: [8: "Chorus"]).song

        #expect(Self.atFirstFill.after(.setStage(.section)).tempo == 90)
        #expect(PracticeSession.new(plain).after(.setStage(.fill)).tempo == 90)
        #expect(PracticeSession.new(plain).after(.setStage(.riff)).tempo == 90)
        #expect(PracticeSession.new(plain).tempo == 100)
    }

    @Test("[SR-233404/AK-yz93] goes on at the last tempo of a target")
    func lastTempo() {
        let session = Self.atFirstFill.after(.setTempo(82), .setStage(.section), .setStage(.fill))

        #expect(session.tempo == 82)
    }

    @Test("[SR-233404/AK-d1r3] starts an added loop at the current tempo")
    func addedLoop() {
        let loop = PracticeAction.addLoop(Self.song.practiceBars[2].range)
        let session = PracticeSession.new(Self.song).after(.setTempo(95), loop)

        #expect(session.tempo == 95)
        #expect(session.after(.setTempo(75), .setStage(.song), loop).tempo == 75)
    }

    @Test("[SR-873031/AK-zp9n] proposes the first fill at the start of the song")
    func firstStep() {
        #expect(PracticeSession.new(Self.song).nextStep == .practise(Self.song.spots[0].id))
    }

    @Test("[SR-873031/AK-cgtb] proposes 5 percent more until the tempo is high enough")
    func faster() {
        #expect(Self.atFirstFill.nextStep == .faster(tempo: 75))
        #expect(Self.atFirstFill.after(.setTempo(89)).nextStep == .faster(tempo: 94))
        #expect(Self.atFirstFill.after(.setStage(.riff), .setTempo(97)).nextStep == .faster(tempo: 100))
        #expect(Self.atFirstFill.after(.setStage(.section)).nextStep == .faster(tempo: 95))
    }

    @Test("[SR-873031/AK-wd4w] proposes the riff after the fill and the section after the riff")
    func wider() {
        let riff = Self.atFirstFill.after(.setTempo(90), .confirm)
        let section = riff.after(.setTempo(100), .confirm)

        #expect(Self.atFirstFill.after(.setTempo(90)).nextStep == .widen(.riff))
        #expect(riff.stage == .riff)
        #expect(riff.after(.setTempo(100)).nextStep == .widen(.section))
        #expect(section.stage == .section)
        #expect(section.sectionIndex == 0)
    }

    @Test("[SR-873031/AK-p4fp] proposes the next place that does not work yet after a section")
    func nextPlace() {
        let ids = Self.song.spots.map(\.id)

        #expect(Self.stepAfterSection(0, knowing: [0: 100]) == .nextSpot(ids[1]))
        #expect(Self.stepAfterSection(0, knowing: [0: 100, 1: 95]) == .nextSpot(ids[1]))
        #expect(Self.stepAfterSection(0, knowing: [0: 100, 1: 100]) == .song)
    }

    @Test("[SR-873031/AK-qsb5] proposes the place of the section if only this one does not work yet")
    func ownPlace() {
        let ids = Self.song.spots.map(\.id)

        #expect(Self.stepAfterSection(1, knowing: [0: 100]) == .nextSpot(ids[1]))
        #expect(Self.stepAfterSection(2, knowing: [0: 100]) == .nextSpot(ids[1]))
    }

    @Test("[SR-873031/AK-wn9v] proposes the next section in a song without places, and at last the song")
    func songWithoutPlaces() {
        let single = PracticeSession.new(Sketch(bars: Sketch.plainPhrase).song)
        let first = PracticeSession.withoutPlaces(sections: 2).after(.setStage(.section), .setTempo(100))
        let second = first.after(.confirm, .setTempo(100))

        #expect(single.after(.setStage(.fill)).stage == .song)
        #expect(single.after(.setStage(.section), .setTempo(100)).nextStep == .song)
        #expect(first.nextStep == .nextSection(1))
        #expect(second.sectionIndex == 1)
        #expect(second.nextStep == .song)
    }

    @Test("[SR-873031/AK-jg38] proposes the last two bars in the whole song far behind a place")
    func lastBars() {
        let sketch = Sketch.threeSections
        let playing = PracticeSession.new(sketch.song).after(.togglePlayback)
        let behind = playing.after(.reach(sketch.start(ofBar: 20)))
        let near = playing.after(.reach(sketch.start(ofBar: 19)))

        #expect(behind.nextStep == .loop(sketch.start(ofBar: 19)..<sketch.start(ofBar: 21)))
        #expect(near.nextStep == .practise(sketch.song.spots[1].id))
    }
}
