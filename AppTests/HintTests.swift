import Testing

@testable import ShedLight

/// Checks what the pictures of the gestures show.
@Suite("Gestures")
struct HintTests {
    @Test("[SR-2f549c/AK-k6tb] shows the finger in a picture that stands still")
    func standsStill() {
        let still: GestureMotion = .init(after: nil)

        #expect(still.tap == 1)
        #expect(still.drag == 1)
        #expect(still.length > 0.9)
    }

    @Test("[SR-2f549c/AK-d8mv] names six gestures, each with a picture of its own")
    func namesGestures() {
        #expect(GestureHint.all.count == 6)
        #expect(Set(GestureHint.all.map(\.motif)).count == 6)
    }

    @Test("[SR-2f549c/AK-d8mv] moves the finger in turns of the same length")
    func movesInTurns() {
        let start: GestureMotion = .init(after: 0)
        #expect(start.drag == 0)
        #expect(start.place == 0)
        #expect(start.length == 0)

        for time: Double in stride(from: 0, to: GestureMotion.period, by: 0.1) {
            let first: GestureMotion = .init(after: time)
            let later: GestureMotion = .init(after: time + GestureMotion.period)
            #expect((0...1).contains(first.tap))
            #expect((0...1).contains(first.place))
            #expect(abs(first.place - later.place) < 1e-6)
        }
    }
}
