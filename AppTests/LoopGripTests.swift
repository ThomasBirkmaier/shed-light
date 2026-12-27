import Testing

@testable import ShedLight

/// Checks which end of a loop a finger takes.
@Suite("Ends of a loop")
struct LoopGripTests {
    /// A loop from 100 to 220 points.
    private let grip: LoopGrip = .init(ends: 100..<220, outerReach: 44)

    @Test(
        "[SR-2fc49c/AK-j6wd] takes an end only near it",
        arguments: [
            (50, nil), (60, .start), (118, .start), (160, nil), (202, .end), (260, .end), (270, nil)
        ] as [(Double, LoopGrip.Side?)]
    )
    func takesEnd(start: Double, side: LoopGrip.Side?) {
        #expect(grip.side(at: start) == side)
        #expect(grip.side(at: start, movingBy: -10) == side)
        #expect(grip.side(at: start, movingBy: 10) == side)
    }

    @Test("[SR-2fc49c/AK-j6wd] takes an end from farther inside if the finger goes out of the loop")
    func takesEndFromInside() {
        #expect(grip.side(at: 140) == nil)
        #expect(grip.side(at: 140, movingBy: -10) == .start)
        #expect(grip.side(at: 140, movingBy: 10) == nil)
        #expect(grip.side(at: 180, movingBy: 10) == .end)
        #expect(grip.side(at: 180, movingBy: -10) == nil)
    }

    @Test("[SR-2fc49c/AK-vb3m] takes the end to which the finger goes from the middle of a short loop")
    func takesEndByDirection() {
        let short: LoopGrip = .init(ends: 100..<118, outerReach: 44)
        #expect(short.side(at: 99) == .start)
        #expect(short.side(at: 119) == .end)
        #expect(short.side(at: 108) == nil)
        #expect(short.side(at: 108, movingBy: -10) == .start)
        #expect(short.side(at: 110, movingBy: 10) == .end)
    }
}
