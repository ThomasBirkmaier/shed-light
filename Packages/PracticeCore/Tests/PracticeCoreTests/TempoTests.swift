import Testing

import class Foundation.JSONDecoder
import class Foundation.JSONEncoder

@testable import PracticeCore

/// Checks the tempo in quarter notes per minute and how it holds for the whole song.
@Suite
struct TempoTests {
    /// Returns a session that plays bars 7 to 9 of a song with these tempos.
    private static func playing(_ tempos: [Int: Int]) -> PracticeSession {
        var sketch = Sketch.threeSections
        sketch.tempos = tempos
        return PracticeSession.new(sketch.song).after(.loopBars(6..<9), .togglePlayback)
    }

    @Test(
        "[SR-4198c2/AK-sf15] plays at 30 to 120 percent of the original tempo",
        arguments: [(1, 48), (48, 48), (133, 133), (500, 192), (.min, 48), (.max, 192)])
    func tempoLimits(chosen: Int, played: Int) {
        let session = Self.playing([0: 160]).after(.setTempo(beatsPerMinute: chosen))

        #expect(session.beatsPerMinute == played)
        #expect(session.round.tempoRatio == Double(played) / 160)
        #expect(session.supportedBeatsPerMinute == 48...192)
    }

    @Test("[SR-4198c2/AK-sf15] offers no step beyond 30 or 120 percent of the original tempo")
    func tempoEnds() {
        let playing = Self.playing([0: 160])

        #expect(playing.after(.stepTempo(.min)).beatsPerMinute == 50)
        #expect(playing.after(.stepTempo(.max)).beatsPerMinute == 190)
        #expect(playing.tempoStops.first == 50)
        #expect(playing.tempoStops.last == 190)
    }

    @Test(
        "[SR-fa2c37/AK-nzjf] goes to the next multiple of 5",
        arguments: [(72, 1, 75), (72, -1, 70), (75, 1, 80), (75, -2, 65), (72, .max, 140), (72, .min, 40)])
    func tempoSteps(tempo: Int, steps: Int, played: Int) {
        let session = Self.playing([0: 120]).after(.setTempo(beatsPerMinute: tempo), .stepTempo(steps))

        #expect(session.beatsPerMinute == played)
    }

    @Test("[SR-fa2c37/AK-kphp] stops at the original tempo, but not right beside it")
    func originalStop() {
        let slower = Self.playing([0: 128]).after(.setTempo(beatsPerMinute: 120))
        let steps = (1...3).map { count in slower.after(.stepTempo(count)) }

        #expect(steps.map(\.beatsPerMinute) == [125, 128, 135])
        #expect(steps[1].tempoRatio == 1)
        #expect(steps[2].after(.stepTempo(-1)).tempoRatio == 1)
        #expect(slower.tempoStops == Array(stride(from: 40, through: 125, by: 5)) + [128, 135, 140, 145, 150])
    }

    @Test("[SR-4198c2/AK-hdy5] changes the tempo without another start")
    func tempoWhilePlaying() {
        let playing = Self.playing([0: 120])
        var session = playing
        let effects = (0..<2).map { _ in session.handle(.setTempo(beatsPerMinute: 90)) }

        #expect(effects == [.update, .nothing])
        #expect(session.position == playing.position)
        #expect(session.round.tempoRatio == 0.75)
        #expect(session.round.ranges == playing.round.ranges)
        #expect(session.round.start == playing.round.start)
        #expect(session.nextRound?.tempoRatio == 0.75)
    }

    @Test("[SR-4198c2/AK-bg40] keeps the proportion of all tempos of the song")
    func oneTempo() {
        let session = Self.playing([0: 120, 8: 160]).after(.setTempo(beatsPerMinute: 90), .selectSection(1))
        let whole = session.after(.goTo(session.song.sections[1].range.lowerBound))

        for other in [session, whole] {
            #expect(other.tempoRatio == 0.75)
            #expect(other.round.tempoRatio == 0.75)
            #expect(other.beatsPerMinute == 120)
            #expect(other.originalBeatsPerMinute == 160)
        }
    }

    @Test("[SR-4198c2/AK-q0rq] plays exactly at the original tempo if the drummer chooses its rounded number")
    func exactOriginal() {
        var score = Sketch.threeSections.score
        score = Score(
            notes: score.notes,
            tempoChanges: [TempoChange(position: .zero, microsecondsPerQuarter: 450_113)],
            meterChanges: score.meterChanges,
            markers: score.markers,
            source: score.source
        )
        let session = PracticeSession.new(Song(score: score, audioDuration: nil, edits: .unchanged))
            .after(.setTempo(beatsPerMinute: 100))

        #expect(session.beatsPerMinute == 100)
        #expect(session.originalBeatsPerMinute == 133)
        #expect(session.after(.setTempo(beatsPerMinute: 133)).tempoRatio == 1)
        #expect(session.after(.stepTempo(.max), .stepTempo(-5)).tempoRatio == 1)
    }

    @Test("[SR-fa2c37/AK-yzw5] changes between the original tempo and the last other one")
    func toggle() {
        let new = Self.playing([0: 160])
        let chosen = new.after(.setTempo(beatsPerMinute: 100))

        #expect(new.after(.toggleTempo).beatsPerMinute == 130)
        #expect(new.after(.toggleTempo, .toggleTempo).tempoRatio == 1)
        #expect(chosen.after(.toggleTempo).tempoRatio == 1)
        #expect(chosen.after(.toggleTempo, .toggleTempo) == chosen)
    }

    @Test(
        "[SR-4198c2/AK-brhq] never plays at a tempo that the app could not open again",
        arguments: [97, 98, 101, 103, 112],
        [Int.min, .max])
    func storedLimits(tempo: Int, chosen: Int) throws {
        // Here, 30 or 120 percent are no whole number, and the nearest one can lie beyond.
        let session = Self.playing([0: tempo]).after(.setTempo(beatsPerMinute: chosen))
        let stored = try JSONEncoder().encode(session.record)

        #expect(try JSONDecoder().decode(SongRecord.self, from: stored) == session.record)
    }
}
