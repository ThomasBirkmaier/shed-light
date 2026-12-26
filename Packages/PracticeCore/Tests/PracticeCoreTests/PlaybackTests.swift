import Testing

@testable import PracticeCore

/// Checks where the music starts, stops and goes on.
@Suite
struct PlaybackTests {
    private static let sketch: Sketch = .threeSections

    @Test("[SR-c1ab85/AK-mvds] starts the whole song at the last bar line and a loop at its start")
    func start() {
        var whole = PracticeSession.new(Self.sketch.song)
        let place = Self.sketch.start(ofBar: 9).advanced(by: 5)
        let effect = whole.perform(.goTo(place), .togglePlayback)
        let fill = PracticeSession.new(Self.sketch.song).after(.setStage(.fill), .togglePlayback)

        #expect(effect == .restart)
        #expect(whole.isPlaying)
        #expect(whole.position == Self.sketch.start(ofBar: 9))
        #expect(whole.round.ranges == [Self.sketch.start(ofBar: 9)..<Self.sketch.song.end])
        #expect(fill.position == Self.sketch.start(ofBar: 6))
        #expect(fill.round.ranges == [Self.sketch.start(ofBar: 6)..<Self.sketch.start(ofBar: 9)])
    }

    @Test("[SR-c1ab85/AK-ry5r] stays where the whole song stops and goes back to the start of a loop")
    func stop() {
        let place = Self.sketch.start(ofBar: 7)
        var whole = PracticeSession.new(Self.sketch.song)
        var fill = whole.after(.setStage(.fill))
        let effects = [
            whole.perform(.togglePlayback, .reach(place), .togglePlayback),
            fill.perform(.togglePlayback, .reach(place), .togglePlayback)
        ]

        #expect(effects == [.stop, .stop])
        #expect(!whole.isPlaying && !fill.isPlaying)
        #expect(whole.position == place)
        #expect(fill.position == Self.sketch.start(ofBar: 6))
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
        #expect(next == Round(ranges: [.zero..<Self.sketch.song.end], tempoRatio: 1, countInBeats: 0))
    }

    @Test("[SR-c1ab85/AK-dbdg] stops at the end of the whole song, but repeats a part of it")
    func over() {
        let marked = PracticeSession.new(Self.sketch.song).after(.loopBars(2..<4), .togglePlayback)
        for stage in PracticeStage.allCases {
            var session = marked.after(.setStage(stage))
            let next = session.nextRound
            let effect = session.handle(.finishRound)
            let isWhole = stage == .song

            #expect(effect == (isWhole ? .stop : .nothing))
            #expect((next == nil) == isWhole)
            #expect(session.isPlaying != isWhole)
            #expect(session.position == session.loop.lowerBound)
            #expect(session.round.ranges == [session.loop])
        }
    }

    @Test("[SR-c1ab85/AK-xqvf] goes on from a bar line when the drummer goes to another place")
    func jump() {
        let playing = PracticeSession.new(Self.sketch.song).after(.togglePlayback)
        let within = playing.after(.goTo(Self.sketch.start(ofBar: 9).advanced(by: 20_000)))
        let atEnd = playing.after(.goTo(Self.sketch.song.end))

        #expect(within.position == Self.sketch.start(ofBar: 9))
        #expect(within.round.ranges == [Self.sketch.start(ofBar: 9)..<Self.sketch.song.end])
        #expect(atEnd.position == .zero)
        #expect(atEnd.sectionIndex == 0)
        #expect(atEnd.round.ranges == [.zero..<Self.sketch.song.end])
    }
}
