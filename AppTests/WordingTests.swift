import CoreGraphics
import Notation
import PracticeCore
import Testing

@testable import ShedLoop

/// Checks what the screen says about the state of practicing.
@Suite("Words")
struct WordingTests {
    /// The song that the test practices.
    private let rehearsal: Rehearsal = .init()

    /// The words for the present state.
    private var words: PracticeWording { PracticeWording(session: rehearsal.model.session) }

    /// Goes to the start of a bar, counted from 1.
    private func go(toBar number: Int) {
        rehearsal.model.send(.goTo(rehearsal.bars(number, to: number).lowerBound))
    }

    @Test(
        "[SR-daf96f/AK-bx39] names marked bars by their place in the section",
        arguments: [(5..<8, "Bars 2–4"), (5..<6, "Bar 2"), (4..<12, "Verse"), (10..<14, "4 bars")])
    func namesBars(bars: Range<Int>, name: String) {
        rehearsal.model.send(.loopBars(bars))

        #expect(words.smallestPart == name)
        #expect(words.smallestStage == .bars)
    }

    @Test("[SR-daf96f/AK-nhs7] names the next section two bars before it")
    func namesNextSection() {
        go(toBar: 10)
        #expect(words.status == .bar(6, count: 8))

        go(toBar: 11)
        #expect(words.status == .next("Chorus 1"))

        go(toBar: 44)
        #expect(words.status == .bar(4, count: 4))
    }

    @Test("[SR-daf96f/AK-zmft] offers the marked bars as long as the music is in or near them")
    func offersBars() throws {
        rehearsal.model.send(.selectSpot(try #require(rehearsal.model.session.song.spots.first).id))
        rehearsal.model.send(.loopBars(5..<8))
        rehearsal.model.send(.setStage(.song))
        for (bar, name): (Int, String) in [(6, "Bars 2–4"), (10, "Bars 2–4"), (11, "Fill 2")] {
            go(toBar: bar)
            #expect(words.smallestPart == name)
        }
    }

    @Test("[SR-29f155/AK-qtkw] names a bar by its number in the section, a section by its name, and a fill")
    func namesBarsOfSong() {
        let captions: [String] = rehearsal.model.picture.song.measures.compactMap(\.caption)

        #expect(captions.prefix(5) == ["Intro", "2", "3", "4 Fill", "Verse"])
    }

    @Test("[SR-2d11dd/AK-rcmk] fills half of the ring after one of two bars")
    func fillsRing() {
        rehearsal.model.send(.loopBars(4..<6))
        #expect(rehearsal.model.roundShare == 0)

        rehearsal.model.send(.togglePlayback)
        while rehearsal.model.place < rehearsal.bars(6, to: 6).lowerBound {
            rehearsal.clock.time += 0.001
            _ = rehearsal.model.follow(at: rehearsal.clock.time)
        }

        #expect(abs(rehearsal.model.roundShare - 0.5) < 0.01)
    }

    @Test("[SR-efe3d4/AK-mym0] takes a value away after a moment, and not while the finger still changes it")
    func hidesValue() async throws {
        let model: BubbleModel = .init()
        let bubble: Bubble = .init(value: "120", name: "BPM", share: 0.5, point: .zero)
        model.show(bubble)
        model.release(after: 0.02)
        model.show(bubble)
        try await Task.sleep(for: .milliseconds(60))
        #expect(model.bubble == bubble)

        model.release(after: 0.02)
        for _: Int in 0..<200 where model.bubble != nil {
            try await Task.sleep(for: .milliseconds(20))
        }
        #expect(model.bubble == nil)
        #expect(BubbleModel.stay == 0.65)
    }
}
