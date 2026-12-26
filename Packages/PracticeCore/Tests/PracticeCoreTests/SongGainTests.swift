import Testing

@testable import PracticeCore

/// Checks with which gain the recordings of a song play.
@Suite
struct SongGainTests {
    /// A song whose recordings call for a gain of -6 decibels.
    private static let start: PracticeSession = {
        var record = SongRecord.new
        record.suggestGain(-6)
        return PracticeSession(song: Sketch.threeSections.song, record: record, settings: .standard)
    }()

    private static let unmatched: PracticeSettings = .changed { settings in settings.matchesLoudness = false }

    @Test("[SR-7c8cb8/AK-vb9h] plays with the gain that the recordings call for")
    func suggested() {
        #expect(Self.start.gainDecibels == -6)
        #expect(Self.start.after(.setSettings(Self.unmatched)).gainDecibels == 0)
        #expect(PracticeSession.new(Sketch.threeSections.song).gainDecibels == 0)
    }

    @Test("[SR-7c8cb8/AK-q6q6] plays with the gain that the drummer chose")
    func chosen() {
        let session = Self.start.after(.setGain(decibels: 2.5))

        #expect(session.gainDecibels == 2.5)
        #expect(session.after(.setSettings(Self.unmatched)).gainDecibels == 2.5)
        #expect(session.after(.setGain(decibels: nil)).gainDecibels == -6)
    }

    @Test("[SR-7c8cb8/AK-nfqh] keeps the gain of the drummer when new recordings come")
    func newRecordings() {
        var session = Self.start.after(.setGain(decibels: 2.5))
        session.record.suggestGain(3)

        #expect(session.gainDecibels == 2.5)
        #expect(session.after(.setGain(decibels: nil)).gainDecibels == 3)
    }

    @Test(
        "[SR-7c8cb8/AK-ffc7] limits the gain",
        arguments: [(-30, -24), (30, 24), (.infinity, 24), (.nan, 0)] as [(Double, Double)]
    )
    func limits(gain: Double, played: Double) {
        var record = SongRecord.new
        record.suggestGain(gain)
        let new = PracticeSession.new(Sketch.threeSections.song)

        #expect(PracticeSession(song: new.song, record: record, settings: .standard).gainDecibels == played)
        #expect(new.after(.setGain(decibels: gain)).gainDecibels == played)
    }

    @Test("[SR-7c8cb8/AK-t3cy] plays on while the gain changes")
    func goesOn() {
        let playing = Self.start.after(.togglePlayback, .reach(Sketch.threeSections.start(ofBar: 5)))
        var session = playing
        let effect = session.handle(.setGain(decibels: 4))

        #expect(effect == .nothing)
        #expect(session.isPlaying)
        #expect(session.position == playing.position)
        #expect(session.round == playing.round)
    }
}
