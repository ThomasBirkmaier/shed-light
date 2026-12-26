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

    /// What the line of the song shows.
    private var line: SongLineContent { rehearsal.model.line }

    /// The place that plays.
    private var position: Position { rehearsal.model.session.position }

    /// Goes to the start of a bar, counted from 1.
    private func go(toBar number: Int) {
        rehearsal.model.send(.goTo(rehearsal.bars(number, to: number).lowerBound))
    }

    @Test(
        "[SR-daf96f/AK-bx39] calls marked bars by their place in the section",
        arguments: [(5..<8, "Bars 2–4"), (5..<6, "Bar 2"), (4..<12, "Verse"), (10..<14, "4 bars")])
    func namesBars(bars: Range<Int>, name: String) {
        rehearsal.model.send(.loopBars(bars))

        #expect(words.target == name)
    }

    @Test("[SR-daf96f/AK-nhs7] counts the bars of the section that plays")
    func countsBars() {
        for (bar, text): (Int, String) in [(5, "1 / 8"), (10, "6 / 8"), (44, "4 / 4")] {
            go(toBar: bar)
            #expect(line.bar(at: position) == text)
        }
    }

    @Test("[SR-daf96f/AK-zmft] shows no bar of another section than the chosen one")
    func hidesBarOfOtherSection() {
        rehearsal.model.send(.selectSection(1))
        #expect(line.bar(at: position) == "1 / 8")

        #expect(line.bar(at: rehearsal.bars(20, to: 20).lowerBound) == nil)
    }

    @Test("[SR-29f155/AK-qtkw] names a bar by its number in the section, a section by its name, and a fill")
    func namesBarsOfSong() {
        let captions: [String] = rehearsal.model.picture.song.measures.compactMap(\.caption)

        #expect(captions.prefix(5) == ["Intro", "2", "3", "4 Fill", "Verse"])
    }

    @Test("[SR-efe3d4/AK-mym0] shows a value for as long as the finger changes it, and no longer")
    func hidesValue() {
        let model: BubbleModel = .init()
        let bubble: Bubble = .init(value: "120", name: "BPM", share: 0.5, isMuted: false, point: .zero)
        model.show(bubble)
        #expect(model.bubble == bubble)

        model.release()
        #expect(model.bubble == nil)
    }

    @Test("[SR-611a0a/AK-x6nd] shows the loudness of a silent part in red with an empty ring")
    func marksSilence() {
        var level: SoundLevel = .init(value: 0.8)
        let loud: Bubble = .init(of: level, name: "Song", point: .zero)
        level.isMuted = true
        let silent: Bubble = .init(of: level, name: "Song", point: .zero)

        #expect(loud == Bubble(value: "80", name: "Song", share: 0.8, isMuted: false, point: .zero))
        #expect(silent == Bubble(value: "80", name: "Song", share: 0, isMuted: true, point: .zero))
    }

    @Test("[SR-611a0a/AK-t5ks] offers a loudness for the drums only with a recording of their own")
    func offersDrums() {
        #expect(LevelPart.all(hasDrums: true).map(\.rawValue) == ["Song", "Drums", "Click"])
        #expect(LevelPart.all(hasDrums: false).map(\.rawValue) == ["Song", "Click"])
    }

    @Test(
        "[SR-cae53c/AK-t7qe] tells in the library what repeats and how fast, or which section of the song plays"
    )
    func summarizes() throws {
        rehearsal.model.send(.selectSpot(try #require(rehearsal.model.session.song.spots.first).id))
        #expect(words.summary == "Fill 1 in the loop, 112 BPM")

        rehearsal.model.send(.setStage(.section))
        #expect(words.summary == "\(words.sectionName) in the loop, 112 BPM")

        rehearsal.model.send(.setStage(.song))
        #expect(words.summary == "\(words.sectionName), 112 BPM")
    }
}
