import Testing

@testable import PracticeCore

/// Checks which best tempo the app remembers.
@Suite
struct BestTempoTests {
    private static let song: Song = Sketch.threeSections.song

    /// A session in the loop of the first fill.
    private static let atFirstFill = PracticeSession.new(song).after(.confirm)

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

    @Test("[SR-69ec7d/AK-s5tp] remembers a confirmed tempo even if the drummer leaves the round")
    func leftRound() {
        let fill = Self.song.spots[0]
        let playing = Self.atFirstFill.after(.setTempo(85), .togglePlayback)
        let leaving = [
            PracticeAction.togglePlayback, .skip(1), .setStage(.song), .goTo(.zero), .selectSection(1),
            .setTempo(60), .stepTempo(1),
            .selectSpot(Self.song.spots[1].id), .addLoop(Self.song.practiceBars[2].range)
        ]

        for action in leaving {
            #expect(playing.after(.confirm, action).record.best(for: fill) == 85)
            #expect(playing.after(action).record.best(for: fill) == 0)
        }
        #expect(playing.after(.confirm, .confirm, .togglePlayback).record.best(for: fill) == 0)
    }

    @Test("[SR-69ec7d/AK-t8mw] keeps the progress of a fill when the drummer removes an equal one")
    func removedTwin() {
        let repeating = Sketch(bars: Sketch.phrase + Sketch.phrase).song
        let ids = repeating.spots.map(\.id)
        var fill = PracticeSession.new(repeating)
            .after(.selectSpot(ids[1]), .setTempo(85), .confirm, .togglePlayback)
        var riff = fill.after(.setStage(.riff))
        let effects = [fill.handle(.removeSpot(ids[0])), riff.handle(.removeSpot(ids[0]))]

        #expect(effects == [.update, .update])
        #expect([fill, riff].map(\.tempo) == [90, 80])
        #expect([fill, riff].map(\.round.tempo) == [90, 80])
        #expect(fill.song.spots.map(fill.record.best) == [85])
        #expect(fill.after(.restoreSpots).song.spots.map(fill.record.best) == [85, 85])
    }

    @Test("[SR-69ec7d/AK-q22x] keeps a confirmed tempo for the equal fill when the playing one goes")
    func removedSelf() {
        let repeating = Sketch(bars: Sketch.phrase + Sketch.phrase).song
        let ids = repeating.spots.map(\.id)
        let session = PracticeSession.new(repeating)
            .after(.selectSpot(ids[0]), .setTempo(85), .togglePlayback, .confirm, .removeSpot(ids[0]))

        #expect(session.target == .fill(spot: ids[1]))
        #expect(session.song.spots.map(session.record.best) == [85])
    }

    @Test("[SR-69ec7d/AK-bfcr] keeps the progress of equal fills when a new export has more or fewer of them")
    func twinsInNewExport() {
        func bests(from old: [Sketch.Bar], to new: [Sketch.Bar]) -> [Int] {
            let first = Sketch(bars: old).song
            let practised = PracticeSession.new(first)
                .after(.selectSpot(first.spots[0].id), .setTempo(100), .confirm)
            return Sketch(bars: new).song.spots.map(practised.record.best)
        }
        let two = Sketch.phrase + Sketch.phrase

        #expect(bests(from: Sketch.plainPhrase + two, to: Sketch.phrase + two) == [100, 100, 100])
        #expect(bests(from: two, to: Sketch.plainPhrase + Sketch.phrase) == [100])
    }
    @Test("[SR-69ec7d/AK-hmrs] keeps the progress of a fill that came with a new export")
    func laterTwin() {
        let exports = [
            Sketch.phrase + Sketch.plainPhrase, Sketch.phrase + Sketch.phrase,
            Sketch.plainPhrase + Sketch.phrase
        ]
        let songs = exports.map { bars in Sketch(bars: bars).song }
        let practised = PracticeSession.new(songs[0])
            .after(.selectSpot(songs[0].spots[0].id), .setTempo(100), .confirm)
        let second = PracticeSession(song: songs[1], record: practised.record, settings: .standard)
        let third = PracticeSession(song: songs[2], record: second.record, settings: .standard)

        #expect(songs.map(\.spots.count) == [1, 2, 1])
        #expect(songs[2].spots.map(third.record.best) == [100])
        #expect(third.after(.setStage(.fill)).tempo == 100)
    }
}
