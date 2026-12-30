import Testing

@testable import PracticeCore

/// Checks where the music starts, stops and goes on.
@Suite
struct PlaybackTests {
    private static let sketch: Sketch = .threeSections

    /// A place in the second half of bar 8.
    private static let withinBar8: Position = sketch.start(ofBar: 7).advanced(by: 40_000)

    /// Returns sessions with the whole song and with a loop from bar 7 to 9 that have come to bar 8.
    private static func playing(countInBars: Int) -> [PracticeSession] {
        let settings = PracticeSettings.changed { settings in settings.countInBars = countInBars }
        let whole = PracticeSession.new(sketch.song, settings: settings)
        return [whole, whole.after(.loopBars(6..<9))]
            .map { session in session.after(.togglePlayback, .reach(withinBar8)) }
    }

    @Test("[SR-c1ab85/AK-mvds] goes on where the music stopped, or counts in to its bar", arguments: [0, 1])
    func goOn(countInBars: Int) {
        let place = countInBars == 0 ? Self.withinBar8 : Self.sketch.start(ofBar: 7)
        for playing in Self.playing(countInBars: countInBars) {
            let stopped = playing.after(.togglePlayback)
            var session = stopped
            let effect = session.handle(.togglePlayback)

            #expect(effect == .restart)
            #expect(session.isPlaying)
            #expect(session.position == place)
            #expect(session.round.start == place)
            #expect(session.round.ranges == [session.loop])
            #expect(session.round == stopped.round)
        }
    }

    @Test("[SR-c1ab85/AK-ry5r] stays where the music stops")
    func stop() {
        for playing in Self.playing(countInBars: 1) {
            var session = playing
            let effect = session.handle(.togglePlayback)

            #expect(effect == .stop)
            #expect(!session.isPlaying)
            #expect(session.position == Self.withinBar8)
        }
    }

    @Test("[SR-c1ab85/AK-b8zr] starts from the start if the music stopped at the end")
    func startAtEnd() {
        for playing in Self.playing(countInBars: 0) {
            let end = playing.loop.upperBound
            let stopped = playing.after(.reach(end), .togglePlayback)

            #expect(stopped.position == end)
            #expect(stopped.after(.togglePlayback).position == playing.loop.lowerBound)
        }
    }

    @Test("[SR-b2803c/AK-gt8v] starts over whether the music plays or not", arguments: [0, 1])
    func startOver(countInBars: Int) {
        for playing in Self.playing(countInBars: countInBars) {
            for before in [playing, playing.after(.togglePlayback)] {
                var session = before
                let effect = session.handle(.startOver)

                #expect(effect == .restart)
                #expect(session.isPlaying)
                #expect(session.position == session.loop.lowerBound)
                #expect(session.round.start == session.position)
                #expect(session.round.countInBeats == countInBars * 4)
            }
        }
    }

    @Test("[SR-c1ab85/AK-x21k] starts the whole song again at its end if it repeats")
    func end() {
        let settings = PracticeSettings.changed { settings in settings.repetition = .song }
        var session = PracticeSession.new(Self.sketch.song, settings: settings)
        let start = session.perform(.goTo(Self.sketch.start(ofBar: 9)), .togglePlayback)
        let next = session.nextRound
        let end = session.perform(.finishRound)

        #expect([start, end] == [.restart, .nothing])
        #expect(session.isPlaying)
        #expect(session.position == .zero)
        #expect(session.round == next)
        #expect(next?.start == .zero)
        #expect(next?.ranges == [.zero..<Self.sketch.song.end])
        #expect(next?.countInBeats == 0)
    }

    @Test(
        "[SR-c1ab85/AK-dbdg] stops at the end of the whole song, but repeats a part of it",
        arguments: [Repetition.off, .list])
    func over(repetition: Repetition) {
        let settings = PracticeSettings.changed { settings in settings.repetition = repetition }
        let choices: [PracticeAction] = [.goTo(.zero), .loopBars(2..<4), .selectSection(1)]
        for choice in choices {
            var session = PracticeSession.new(Self.sketch.song, settings: settings)
                .after(.togglePlayback, choice)
            let next = session.nextRound
            let effect = session.handle(.finishRound)
            let isWhole = session.stage == .song

            #expect(effect == (isWhole ? .stop : .nothing))
            #expect((next == nil) == isWhole)
            #expect(session.isPlaying != isWhole)
            #expect(session.position == session.loop.lowerBound)
            #expect(session.round.ranges == [session.loop])
        }
    }

    @Test("[SR-c1ab85/AK-xqvf] goes on at the place to which the drummer goes")
    func jump() {
        let playing = PracticeSession.new(Self.sketch.song).after(.togglePlayback)
        let place = Self.sketch.start(ofBar: 9).advanced(by: 20_000)
        let within = playing.after(.goTo(place))

        #expect(within.position == place)
        #expect(within.round.start == place)
        #expect(within.round.ranges == [.zero..<Self.sketch.song.end])
        #expect(within.isPlaying)
    }

    @Test("plays from the start if it still plays when the drummer goes to the end")
    func jumpToEnd() {
        let atEnd = PracticeSession.new(Self.sketch.song)
            .after(.togglePlayback, .goTo(Self.sketch.song.end))

        #expect(atEnd.position == .zero)
        #expect(atEnd.sectionIndex == 0)
        #expect(atEnd.round.start == .zero)
    }

    @Test("[SR-c1ab85/AK-xqvf] starts at the start if the drummer went to a place behind the end")
    func behindEnd() {
        let end = Self.sketch.song.end
        let waiting = PracticeSession.new(Self.sketch.song).after(.goTo(end.advanced(by: 100)))

        #expect(waiting.position == end)
        #expect(waiting.after(.togglePlayback).position == .zero)
    }
}
