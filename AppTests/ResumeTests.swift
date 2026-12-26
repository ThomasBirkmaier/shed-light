import PracticeCore
import Testing

@testable import ShedLoop

/// Checks what the screen keeps when the open song gets new files.
@Suite("Going on with a new version")
struct ResumeTests {
    @Test("[SR-6ca7dd/AK-n6p5] keeps the loop that rests")
    func keepsRestingLoop() {
        let old: PracticeModel = Rehearsal().model
        old.send(.loopBars(1..<3))
        old.send(.setStage(.song))
        let new: PracticeModel = Rehearsal().model

        new.keepRestingLoop(of: old)

        #expect(new.restingLoop == old.restingLoop)
        #expect(new.restingLoop != nil)
        new.handle(.toggleLoop)
        #expect(new.session.loopBars == 1..<3)
    }

    @Test("has no loop that rests after one without it")
    func keepsNothing() {
        let new: PracticeModel = Rehearsal().model
        new.keepRestingLoop(of: Rehearsal().model)

        #expect(new.restingLoop == nil)
    }
}
