import PracticeCore
import Testing

@testable import ShedLight

/// Checks what the app keeps of a song while the drummer practices it.
@Suite("Keeping a song")
struct KeepingTests {
    /// The song that comes with the app.
    private let rehearsal: Rehearsal = .init()

    @Test("[SR-085b4c/AK-xh2x] keeps the start as the place of a song that is over")
    func keepsStartAfterEnd() throws {
        let model: PracticeModel = rehearsal.model
        let last: PracticeBar = try #require(model.session.song.practiceBars.last)
        model.send(.goTo(last.range.lowerBound))
        model.send(.togglePlayback)
        #expect(rehearsal.kept.session?.position == last.range.lowerBound)

        for _: Int in 0..<1_000 where model.session.isPlaying {
            rehearsal.clock.time += 0.01
            _ = model.follow(at: rehearsal.clock.time)
        }

        #expect(!model.session.isPlaying)
        #expect(rehearsal.kept.session?.position == .zero)
        #expect(rehearsal.kept.session?.record == model.session.record)
    }

    @Test("keeps a setting of the practice that the drummer changes")
    func keepsSettings() {
        rehearsal.model.set(\.countInBars, to: 2)

        #expect(rehearsal.kept.session?.settings.countInBars == 2)
    }

    @Test("[SR-085b4c/AK-p3sk] keeps nothing more once the library has another version of the song")
    func retires() {
        let model: PracticeModel = rehearsal.model
        model.send(.loopBars(1..<3))
        let kept: PracticeSession? = rehearsal.kept.session
        #expect(kept?.loopBars == 1..<3)

        model.retire()
        model.send(.loopBars(4..<6))

        #expect(rehearsal.kept.session == kept)
    }
}
