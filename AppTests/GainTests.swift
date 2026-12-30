import PracticeCore
import Testing

@testable import ShedLight

/// Checks how the drummer changes the loudness of a song.
@Suite("Loudness of a song")
struct GainTests {
    /// Creates a session whose recordings call for a gain.
    private func session(suggesting gain: Double) -> PracticeSession {
        var record: SongRecord = .new
        record.suggestGain(gain)
        return PracticeSession(song: Rehearsal().model.session.song, record: record, settings: .standard)
    }

    @Test("[SR-76200e/AK-w4gn] says how loud a song plays and who decided it")
    func describesGain() {
        var session: PracticeSession = session(suggesting: -3.27)
        #expect(GainWords(session).value == "-3.3 dB")
        #expect(GainWords(session).text == "Set to match the other songs.")
        #expect(!GainWords(session).isChosen)

        _ = session.handle(.setGain(decibels: 2.5))
        #expect(GainWords(session).value == "+2.5 dB")
        #expect(GainWords(session).text == "Set by hand.")
        #expect(GainWords(session).isChosen)

        _ = session.handle(.setGain(decibels: nil))
        var settings: PracticeSettings = session.settings
        settings.matchesLoudness = false
        _ = session.handle(.setSettings(settings))
        #expect(GainWords(session).value == "0 dB")
        #expect(GainWords(session).text == "As recorded.")
        #expect(!GainWords(session).isChosen)
    }

    @Test("[SR-76200e/AK-b7sc] changes the gain in steps of half a decibel along the bar")
    func measuresBar() {
        #expect(GainScale.share(of: -24) == 0)
        #expect(GainScale.share(of: 0) == 0.5)
        #expect(GainScale.share(of: 24) == 1)
        #expect(GainScale.decibels(at: 0.5) == 0)
        #expect(GainScale.decibels(at: 0.56) == 3)
        #expect(GainScale.decibels(at: 0.565) == 3)
        #expect(GainScale.decibels(at: 1) == 24)
    }

    @Test("[SR-76200e/AK-m2qd] keeps the gain of the app until a finger goes on by a step")
    func pullsGain() {
        var session: PracticeSession = session(suggesting: -3.27)
        let first: GainPull = .init(on: session)
        #expect(first.choice(after: 0) == nil)
        #expect(first.choice(after: -0.002) == nil)
        #expect(first.choice(after: 0.1) == 1.5)

        _ = session.handle(.setGain(decibels: first.choice(after: 0.1)))
        #expect(session.gainDecibels == 1.5)
        // The system takes the finger away.
        _ = session.handle(.setGain(decibels: first.chosen))
        #expect(session.gainDecibels == -3.27)
        #expect(session.record.chosenGain == nil)

        _ = session.handle(.setGain(decibels: 2.5))
        let second: GainPull = .init(on: session)
        #expect(second.choice(after: 0) == 2.5)
        #expect(second.choice(after: -0.1) == -2.5)
        #expect(second.choice(after: 1) == 24)
    }

    @Test("[SR-76200e/AK-p9hr] changes the loudness while the song plays")
    func changesSound() {
        let rehearsal: Rehearsal = .init()
        rehearsal.model.send(.togglePlayback)
        rehearsal.clock.time += 1
        rehearsal.model.send(.setGain(decibels: 4))

        #expect(rehearsal.player.gain == 4)
        #expect(rehearsal.model.session.isPlaying)
        #expect(rehearsal.player.startCount == 1)

        rehearsal.model.send(.setGain(decibels: nil))
        #expect(rehearsal.player.gain == 0)
    }
}
