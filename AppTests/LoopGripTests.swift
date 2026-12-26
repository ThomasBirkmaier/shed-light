import Testing

@testable import ShedLoop

/// Checks which end of a loop a finger takes, and how that end moves.
@Suite("Ends of a loop")
struct LoopGripTests {
    /// Puts a finger down near a loop from 100 to 200 points.
    private func grip(at start: Double) -> LoopGrip {
        LoopGrip(ends: 100..<200, outerReach: 44, start: start)
    }

    @Test(
        "[SR-2fc49c/AK-j6wd] takes an end only near it",
        arguments: [
            (50, nil), (60, .start), (118, .start), (150, nil), (182, .end), (240, .end), (250, nil)
        ] as [(Double, LoopGrip.Side?)]
    )
    func takesEnd(start: Double, side: LoopGrip.Side?) {
        #expect(grip(at: start).side(movingTo: start - 10) == side)
        #expect(grip(at: start).side(movingTo: start + 10) == side)
    }

    @Test(
        "[SR-2fc49c/AK-vb3m] takes the end to which the finger goes if both are near",
        arguments: [99, 110, 121])
    func takesEndByDirection(start: Double) {
        let grip: LoopGrip = .init(ends: 100..<120, outerReach: 44, start: start)
        #expect(grip.side(movingTo: start - 10) == .start)
        #expect(grip.side(movingTo: start + 10) == .end)
    }

    @Test("[SR-2fc49c/AK-j6wd] lets the end go with the finger and come under it on the way")
    func movesEnd() {
        let grip: LoopGrip = grip(at: 60)
        #expect(grip.place(of: .start, fingerAt: 60) == 100)
        #expect(grip.place(of: .start, fingerAt: 50) == 85)
        #expect(grip.place(of: .start, fingerAt: -20) == -20)
        #expect(grip.place(of: .start, fingerAt: 160) == 160)
    }
}
