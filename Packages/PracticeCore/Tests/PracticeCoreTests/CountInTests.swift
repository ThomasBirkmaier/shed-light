import Testing

@testable import PracticeCore

/// Checks when the app counts in, and for how many beats.
@Suite
struct CountInTests {
    /// Returns the first round of a song with these bars, the number of bars to count in, and the first bar to play.
    private static func firstRound(_ bars: [Sketch.Bar], countInBars: Int = 1, from bar: Int = 0) -> Round {
        let settings = PracticeSettings.changed { settings in settings.countInBars = countInBars }
        let sketch = Sketch(bars: bars)
        return PracticeSession.new(sketch.song, settings: settings)
            .after(.goTo(sketch.start(ofBar: bar)), .togglePlayback)
            .round
    }

    @Test(
        "[SR-59e853/AK-k227] counts in the chosen bars at the start and never between two rounds",
        arguments: [(0, 0), (1, 4), (2, 8), (-1, 0), (.max, 8)])
    func countIn(bars: Int, beats: Int) {
        let settings = PracticeSettings.changed { settings in
            settings.countInBars = bars
            settings.repetition = .song
        }
        for choice in [.goTo(.zero), .loopBars(2..<4), .selectSection(1)] as [PracticeAction] {
            let session = PracticeSession.new(Sketch.threeSections.song, settings: settings)
                .after(choice, .togglePlayback)

            #expect(session.round.countInBeats == beats)
            #expect(session.nextRound?.countInBeats == 0)
            #expect(session.after(.finishRound).round.countInBeats == 0)
            #expect(session.after(.togglePlayback, .togglePlayback).round.countInBeats == beats)
        }
    }

    @Test("[SR-59e853/AK-hp5m] starts at once unless told otherwise")
    func standardCountIn() {
        let session = PracticeSession.new(Sketch.threeSections.song).after(.togglePlayback)

        #expect(session.round.countInBeats == 0)
        #expect(PracticeSettings.supportedCountInBars == 0...2)
    }

    @Test("[SR-59e853/AK-qdct] counts the beats of the first bar, or four if it has fewer than 3 or over 16")
    func countInBeats() {
        let half: Sketch.Bar = [.snare: "X-X-X-X-"]
        let long: Sketch.Bar = [.snare: .init(repeating: "X---", count: 17)]

        #expect(Self.firstRound([Sketch.waltz]).countInBeats == 3)
        #expect(Self.firstRound([half, half]).countInBeats == 4)
        #expect(Self.firstRound([Sketch.groove]).countInBeats == 4)
        #expect(Self.firstRound([long, long]).countInBeats == 4)
        #expect(Self.firstRound([Sketch.groove, Sketch.waltz], from: 1).countInBeats == 3)
    }

    @Test(
        "[SR-59e853/AK-z63h] counts in a long bar only once, and never more than 16 beats",
        arguments: [(7, 14), (8, 16), (9, 9), (16, 16), (17, 8)])
    func longCountIn(quarters: Int, beats: Int) {
        let bar: Sketch.Bar = [.snare: .init(repeating: "X---", count: quarters)]

        #expect(Self.firstRound([bar, bar], countInBars: 2).countInBeats == beats)
    }

    @Test("[SR-59e853/AK-sfxh] counts on or anew if the drummer changes the loop while it counts in")
    func changeWhileCounting() {
        let settings = PracticeSettings.changed { settings in settings.countInBars = 2 }
        let silent = PracticeSession.new(Sketch.threeSections.song, settings: settings)
            .after(.loopBars(6..<9))
        let changes: [(PracticeAction, PlaybackEffect)] = [
            (.releaseLoop, .move), (.skip(1), .restart), (.goTo(.zero), .restart)
        ]
        for (change, expected) in changes {
            var counting = silent.after(.togglePlayback)
            var playing = counting.after(.reach(counting.position.advanced(by: 1)))

            #expect(counting.handle(change) == expected)
            #expect(counting.round.countInBeats == 8)
            #expect(playing.handle(change) == expected)
            #expect(playing.round.countInBeats == 0)
            #expect(silent.after(change).round.countInBeats == 8)
        }
    }

    @Test("[SR-59e853/AK-sfxh] still counts in after the player has reported the place where it starts")
    func reportedStart() {
        let settings = PracticeSettings.changed { settings in settings.countInBars = 2 }
        var counting = PracticeSession.new(Sketch.threeSections.song, settings: settings)
            .after(.loopBars(6..<9), .togglePlayback)
        counting.perform(.reach(counting.position))

        #expect(counting.handle(.releaseLoop) == .move)
        #expect(counting.round.countInBeats == 8)
    }
}
