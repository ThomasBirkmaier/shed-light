import Testing

@testable import PracticeCore

/// Checks the way from a single fill to the whole song.
@Suite
struct PracticePathTests {
    private static let song: Song = Sketch.threeSections.song

    /// A session in the loop of the first fill.
    private static let atFirstFill = PracticeSession.new(song).after(.confirm)

    /// Returns a session in which the drummer can play a fill within its riff.
    private static func knowing(_ indices: [Int]) -> PracticeSession {
        var record = SongRecord.new
        for index in indices {
            record.confirm(100, for: .riff(spot: song.spots[index].id))
        }
        return PracticeSession(song: song, record: record, settings: .standard)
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
        let section = [PracticeAction.setStage(.section), .setTempo(100)]
        func step(knowing indices: [Int]) -> PracticeStep {
            section.reduce(into: Self.knowing(indices)) { session, action in _ = session.handle(action) }
                .nextStep
        }

        #expect(step(knowing: [0]) == .nextSpot(ids[1]))
        #expect(step(knowing: [0, 1]) == .song)
    }

    @Test("[SR-873031/AK-wn9v] proposes the next section in a song without places")
    func songWithoutPlaces() {
        let session = PracticeSession.new(Sketch(bars: Sketch.plainPhrase).song)
        let section = session.after(.setStage(.section), .setTempo(100))

        #expect(section.nextStep == .nextSection(0))
        #expect(session.after(.setStage(.fill)).stage == .song)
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

    @Test("[SR-69ec7d/AK-ghm3] remembers the tempo that the drummer confirmed")
    func confirmedTempo() {
        let first = Self.song.spots[0]
        let session = Self.atFirstFill.after(.setTempo(85), .confirm)

        #expect(session.record.best(for: first) == 85)
        #expect(Self.atFirstFill.after(.setTempo(85)).record.best(for: first) == 0)
    }

    @Test("[SR-69ec7d/AK-s3m8] keeps the highest tempo when the drummer confirms a lower one")
    func highestTempo() {
        let session = Self.atFirstFill.after(.setTempo(85), .confirm, .setTempo(60), .confirm)

        #expect(session.record.best(for: Self.song.spots[0]) == 85)
        #expect(session.tempo == 65)
    }

    @Test("[SR-69ec7d/AK-xxph] counts a fill for all fills with the same strokes")
    func twins() {
        let repeating = Sketch(bars: Sketch.phrase + Sketch.phrase).song
        let session = PracticeSession.new(repeating)
            .after(.selectSpot(repeating.spots[1].id), .setTempo(80), .confirm)

        #expect(repeating.spots.map(session.record.best) == [80, 80])
        #expect(session.after(.selectSpot(repeating.spots[0].id)).tempo == 85)
    }
}
