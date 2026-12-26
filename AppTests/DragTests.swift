import CoreGraphics
import PracticeCore
import Testing

@testable import ShedLoop

/// Checks how a finger changes the tempo and a loudness.
@Suite("Values under a finger")
struct DragTests {
    /// The song that the test practices, originally at 112 quarter notes per minute.
    private let rehearsal: Rehearsal = .init()

    /// Returns the tempos that a finger sets on a short bar after it moved by some points, one after the other.
    private func tempos(from tempo: Int, after ways: [CGSize]) throws -> [Int] {
        rehearsal.model.send(.setTempo(beatsPerMinute: tempo))
        let first: CGSize = try #require(ways.first)
        let drag: TempoDrag = .init(in: rehearsal.model.session, along: first, onBarOfWidth: 100)
        return ways.map(drag.tempo)
    }

    @Test("[SR-fa2c37/AK-wqkb] goes from stop to stop with the finger, and also stops at the original tempo")
    func setsTempo() throws {
        let ways: [CGSize] = [12, -12, 24, 4].map { way in CGSize(width: way, height: 0) }

        let tempos: [Int] = try tempos(from: 100, after: ways)

        #expect(tempos == [105, 95, 112, 100])
    }

    @Test("[SR-fa2c37/AK-rjh5] stops at the slowest and the fastest tempo and finds the way back")
    func staysWithinLimits() throws {
        let ways: [CGSize] = [2_000, -2_000, 0].map { way in CGSize(width: way, height: 0) }

        #expect(try tempos(from: 100, after: ways) == [130, 35, 100])
    }

    @Test("[SR-fa2c37/AK-vztg] is faster when the finger moves up")
    func setsTempoUpwards() throws {
        let ways: [CGSize] = [CGSize(width: 0, height: -12), CGSize(width: 40, height: 12)]

        #expect(try tempos(from: 100, after: ways) == [105, 95])
    }

    @Test(
        "[SR-611a0a/AK-w130] is as much louder as the finger moves along the bar",
        arguments: [.zero, CGSize(width: 9, height: -4)])
    func setsLevel(start: CGSize) {
        let drag: LevelDrag = .init(from: SoundLevel(value: 0.5), after: start, isUpright: false)
        let way: CGSize = .init(width: start.width + 50, height: 30)

        #expect(drag.level(after: way, onBarOfLength: 200).value == 0.75)
    }

    @Test("[SR-611a0a/AK-w130] is louder when the finger moves up along a bar that stands")
    func setsUprightLevel() {
        let drag: LevelDrag = .init(from: SoundLevel(value: 0.5), after: .zero, isUpright: true)

        #expect(drag.level(after: CGSize(width: 0, height: -50), onBarOfLength: 200).value == 0.75)
        #expect(drag.level(after: CGSize(width: 0, height: 500), onBarOfLength: 200).value == 0)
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
        let drag: LevelDrag = .init(
            from: SoundLevel(value: 0.5, isMuted: true), after: .zero, isUpright: false
        )

        #expect(!drag.level(after: CGSize(width: 20, height: 0), onBarOfLength: 200).isMuted)
    }
}
