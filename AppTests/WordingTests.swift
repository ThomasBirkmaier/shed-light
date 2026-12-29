import CoreGraphics
import Notation
import PracticeCore
import Testing

@testable import ShedLight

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

    @Test("[SR-f0ccb0/AK-t27n] gives each section a name of its own, also if a marker has a number already")
    func namesSections() {
        let markers: [String] = ["Verse", "Verse", "Verse 2", "Chorus"]
        let bar: Int = TimeSignature.standard.ticksPerBar
        let last: Position = .init(ticks: markers.count * bar)
        let song: Song = .init(
            file: Score(
                notes: [DrumNote(position: last, instrument: .kick, velocity: 100)],
                tempoChanges: [],
                meterChanges: [],
                markers: markers.enumerated().map { index, name in
                    Marker(position: Position(ticks: index * bar), name: name)
                },
                source: .unknown
            ),
            placement: .unmeasured,
            audioDuration: nil,
            edits: .unchanged
        )

        #expect(song.sections.map(song.name) == ["Verse 1", "Verse 3", "Verse 2", "Chorus"])
    }

    @Test("[SR-efe3d4/AK-mym0] shows a number of bars for as long as the finger changes it, and no longer")
    func hidesValue() {
        let model: BubbleModel = .init()
        let bubble: Bubble = .init(barCount: 3, point: .zero)
        model.show(bubble)
        #expect(model.bubble == bubble)

        model.release()
        #expect(model.bubble == nil)
    }

    @Test("[SR-611a0a/AK-t5ks] offers a loudness for the drums only with a recording of their own")
    func offersDrums() {
        #expect(LevelPart.all(hasDrums: true).map(\.rawValue) == ["Song", "Drums", "Click"])
        #expect(LevelPart.all(hasDrums: false).map(\.rawValue) == ["Song", "Click"])
    }

    @Test(
        "[SR-cae53c/AK-t7qe] tells in the library what repeats and how fast, or which section of the song plays"
    )
    func summarizes() {
        rehearsal.model.send(.loopBars(2..<4))
        #expect(words.summary == "Loop: Bars 3–4, 112 BPM")

        rehearsal.model.send(.selectSection(1))
        #expect(words.summary == "Loop: \(words.sectionName), 112 BPM")

        rehearsal.model.send(.releaseLoop)
        #expect(words.summary == "\(words.sectionName), 112 BPM")
    }
}
