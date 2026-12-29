import CoreGraphics
import PracticeCore
import Testing

@testable import ShedLight

/// Checks how a finger changes the tempo and a loudness.
@Suite("Values under a finger")
struct DragTests {
    /// The song that the test practices, originally at 112 quarter notes per minute.
    private let rehearsal: Rehearsal = .init()

    /// The section of the song that has another original tempo, 126 quarter notes per minute.
    private var storm: PositionRange {
        get throws {
            let sections: [PracticeCore.Section] = rehearsal.model.session.song.sections
            return try #require(sections.first { section in section.name == "Storm" }).range
        }
    }

    /// Moves a finger on a short bar for the tempo.
    private func move(_ drag: inout TempoDrag, to way: Double) {
        if let tempo: Int = drag.move(to: way, in: rehearsal.model.shown) {
            rehearsal.model.send(.setTempo(beatsPerMinute: tempo))
        }
    }

    /// Puts a finger on a short bar for the tempo.
    private func press() -> TempoDrag { TempoDrag(in: rehearsal.model.shown, onBarOfWidth: 100) }

    /// Returns the tempos that a finger sets on a short bar after it moved by some points, one after the other.
    private func tempos(from tempo: Int, after ways: [Double]) -> [Int] {
        rehearsal.model.send(.setTempo(beatsPerMinute: tempo))
        var drag: TempoDrag = press()
        return ways.map { way in
            move(&drag, to: way)
            return rehearsal.model.session.beatsPerMinute
        }
    }

    @Test("[SR-fa2c37/AK-wqkb] goes from stop to stop with the finger, and also stops at the original tempo")
    func setsTempo() {
        #expect(tempos(from: 100, after: [12, -12, 24, 4]) == [105, 95, 112, 100])
    }

    @Test("[SR-fa2c37/AK-rjh5] stops at the slowest and the fastest tempo and finds the way back")
    func staysWithinLimits() {
        #expect(tempos(from: 100, after: [2_000, -2_000, 0]) == [130, 35, 100])
    }

    @Test("[SR-fa2c37/AK-rjh5] finds the way back to a tempo between two stops")
    func returnsBetweenStops() throws {
        rehearsal.model.send(.setTempo(beatsPerMinute: 95))
        rehearsal.model.send(.goTo(try storm.lowerBound))
        #expect(rehearsal.model.session.beatsPerMinute == 107)
        var drag: TempoDrag = press()

        for (way, tempo): (Double, Int) in [(12, 110), (0, 107), (-12, 105), (0, 107)] {
            move(&drag, to: way)
            #expect(rehearsal.model.session.beatsPerMinute == tempo)
        }
    }

    @Test("[SR-fa2c37/AK-m2q9] keeps the ratio of the tempo when the song comes to another original tempo")
    func restsAcrossTempoChange() throws {
        var drag: TempoDrag = press()
        move(&drag, to: -36)
        let ratio: Double = rehearsal.model.session.tempoRatio
        #expect(rehearsal.model.session.beatsPerMinute == 95)
        rehearsal.model.send(.goTo(try storm.lowerBound))

        move(&drag, to: -36)
        #expect(rehearsal.model.session.tempoRatio == ratio)
        #expect(rehearsal.model.session.beatsPerMinute == 107)

        move(&drag, to: -24)
        #expect(rehearsal.model.session.beatsPerMinute == 110)
    }

    @Test("[SR-fa2c37/AK-rjh5] finds the way back, and shows it, while another finger marks bars")
    func returnsWhileMarking() {
        rehearsal.model.handle(.preview(.loopBars(2..<4), finger: .zero))
        let start: Int = rehearsal.model.shown.beatsPerMinute
        var drag: TempoDrag = press()

        move(&drag, to: 12)
        #expect(rehearsal.model.shown.beatsPerMinute > start)
        #expect(rehearsal.model.shown.loopBars == 2..<4)

        move(&drag, to: 0)
        #expect(rehearsal.model.shown.beatsPerMinute == start)
        #expect(rehearsal.model.session.beatsPerMinute == start)
        #expect(rehearsal.model.session.stage == .song)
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
