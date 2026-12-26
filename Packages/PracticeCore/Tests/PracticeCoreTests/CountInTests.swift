import Testing

@testable import PracticeCore

/// Checks when the app counts in, and for how many beats.
@Suite
struct CountInTests {
    private static let sketch: Sketch = .threeSections

    /// Returns a session that plays the loop of the first fill.
    private static func playing(
        _ song: Song = sketch.song,
        _ change: (inout PracticeSettings) -> Void = { settings in settings = .standard }
    ) -> PracticeSession {
        PracticeSession.new(song, settings: .changed(change)).after(.setStage(.fill), .togglePlayback)
    }

    @Test(
        "[SR-59e853/AK-k227] counts in as the drummer chose",
        arguments: [
            (CountInRule.everyRound, [4, 4]), (.never, [0, 0]), (.onChange, [4, 0]), (.onStart, [4, 0])
        ]
    )
    func countInRules(rule: CountInRule, beats: [Int]) {
        let session = Self.playing { settings in settings.countIn = rule }

        #expect([session.round.countInBeats, session.after(.finishRound).round.countInBeats] == beats)
    }

    @Test("[SR-59e853/AK-xcwq] plays a loop without bars before it without a gap, even if the tempo jumps")
    func noGap() {
        var sketch = Self.sketch
        sketch.tempos = [0: 120, 8: 140]
        let direct = Self.playing(sketch.song) { settings in settings.leadBars = 0 }
        let added = Self.playing(sketch.song)
            .after(.addLoop(sketch.start(ofBar: 7)..<sketch.start(ofBar: 9)))

        #expect([direct, added].map(\.loopBars) == [7..<9, 7..<9])
        #expect([direct, added].map(\.round.countInBeats) == [4, 4])
        #expect([direct, added].map { session in session.after(.finishRound).round.countInBeats } == [0, 0])
    }

    @Test(
        "[SR-59e853/AK-pqjs] counts in before each round if the tempo jumps back",
        arguments: [(122, 0), (124, 4)])
    func tempoJump(tempo: Int, beats: Int) {
        var sketch = Self.sketch
        sketch.tempos = [0: 120, 8: tempo]

        let standard = Self.playing(sketch.song)
        let atStart = Self.playing(sketch.song) { settings in settings.countIn = .onStart }

        #expect(standard.after(.finishRound).round.countInBeats == beats)
        #expect(atStart.after(.finishRound).round.countInBeats == 0)
    }

    @Test(
        "[SR-59e853/AK-z57y] counts in before a round that is audibly faster",
        arguments: [(50, 0), (120, 4)])
    func fasterRound(tempo: Int, beats: Int) {
        var sketch = Self.sketch
        sketch.tempos = [0: tempo]
        let faster = Self.playing(sketch.song).after(.confirm, .finishRound)

        #expect(faster.round.tempo == 75)
        #expect(faster.round.countInBeats == beats)
        #expect(faster.after(.finishRound).round.countInBeats == 0)
    }

    @Test("[SR-59e853/AK-twq5] counts in before each round if the time signature jumps back")
    func meterJump() {
        let song = Sketch(bars: Sketch.phrase + [Sketch.waltz]).song
        let session = Self.playing(song)

        #expect(session.loopBars == 6..<9)
        #expect(session.after(.finishRound).round.countInBeats == 4)
        #expect(!session.after(.finishRound).round.ranges.isEmpty)
    }

    @Test("[SR-59e853/AK-qdct] counts the beats of the first bar, but four if it has fewer than three")
    func beats() {
        let half: Sketch.Bar = [.snare: "X-X-X-X-"]

        #expect(PracticeSession.new(Sketch(bars: [Sketch.waltz]).song).round.countInBeats == 3)
        #expect(PracticeSession.new(Sketch(bars: [half, half]).song).round.countInBeats == 4)
        #expect(PracticeSession.new(Sketch(bars: [Sketch.groove]).song).round.countInBeats == 4)
    }

    @Test(
        "[SR-59e853/AK-nvr5] looks at the bar from which a section with a rest at its start repeats",
        arguments: [([5], 0), ([5, 10], 4)])
    func jumpAfterRest(jumps: [Int], beats: Int) {
        let rests: [Sketch.Bar] = .init(repeating: Sketch.rest, count: 6)
        var tempos = Sketch(bars: rests + Sketch.plainPhrase)
        var meters = tempos
        for (index, bar) in jumps.enumerated() {
            tempos.tempos[bar] = index == 0 ? 140 : 120
        }
        for bar in Array(0..<5) + Array((jumps.dropFirst().first ?? meters.bars.count)..<meters.bars.count) {
            meters.bars[bar] = bar < rests.count ? [.snare: "------------"] : Sketch.waltz
        }

        for song in [tempos.song, meters.song] {
            let session = PracticeSession.new(song).after(.setStage(.section), .togglePlayback)
            #expect(session.round.ranges.first?.lowerBound == song.practiceBars[5].range.lowerBound)
            #expect(session.after(.finishRound).round.countInBeats == beats)
        }
    }
}
