import PracticeCore
import Testing

@testable import ShedLight

/// Checks how a finger changes the tempo and a loudness.
@Suite("Values under a finger")
struct DragTests {
    /// The song that the test practices, originally at 112 quarter notes per minute.
    private let rehearsal: Rehearsal = .init()

    /// Returns the tempos that a finger sets on a short bar after it moved by some points, one after the other.
    private func tempos(from tempo: Int, after ways: [Double]) -> [Int] {
        rehearsal.model.send(.setTempo(beatsPerMinute: tempo))
        let drag: TempoDrag = .init(in: rehearsal.model.session, onBarOfWidth: 100)
        return ways.map(drag.tempo)
    }

    @Test("[SR-fa2c37/AK-wqkb] goes from stop to stop with the finger, and also stops at the original tempo")
    func setsTempo() {
        #expect(tempos(from: 100, after: [12, -12, 24, 4]) == [105, 95, 112, 100])
    }

    @Test("[SR-fa2c37/AK-rjh5] stops at the slowest and the fastest tempo and finds the way back")
    func staysWithinLimits() {
        #expect(tempos(from: 100, after: [2_000, -2_000, 0]) == [130, 35, 100])
    }

    @Test("[SR-611a0a/AK-w130] is as much louder as the finger moves along the bar, in single percents")
    func setsLevel() {
        let drag: LevelDrag = .init(from: SoundLevel(value: 0.5))

        let values: [Double] = [2.8, 28, 70, 71, -140, 0].map { way in drag.level(after: way).value }

        #expect(values == [0.51, 0.6, 0.75, 0.75, 0, 0.5])
    }

    @Test("[SR-611a0a/AK-w130] stops at silence and at the full loudness and finds the way back")
    func limitsLevel() {
        let drag: LevelDrag = .init(from: SoundLevel(value: 0.5))

        #expect([2_000, -2_000, 0].map { way in drag.level(after: way).value } == [1, 0, 0.5])
    }

    @Test("[SR-611a0a/AK-qpj3] keeps the loudness of a part that is muted")
    func keepsMutedLevel() {
        var level: SoundLevel = .init(value: 0.6)
        level.isMuted = true
        #expect(level.heard == 0)

        level.isMuted = false
        #expect(level.heard == 0.6)
    }

    @Test("[SR-611a0a/AK-rzk1] lets a muted part sound again")
    func soundsAgain() {
        let drag: LevelDrag = .init(from: SoundLevel(value: 0.5, isMuted: true))

        #expect(!drag.level(after: 20).isMuted)
    }

    @Test("[SR-611a0a/AK-x6nd] shows the loudness of a silent part in red")
    func readsLevel() {
        let loud: LevelReading = .init(of: .drums, at: SoundLevel(value: 0.8))
        let silent: LevelReading = .init(of: .drums, at: SoundLevel(value: 0.8, isMuted: true))

        #expect(loud.number == "80" && loud.name == "Drums" && !loud.isMuted)
        #expect(silent.number == "80" && silent.name == "Drums" && silent.isMuted)
    }
}
