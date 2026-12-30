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

    /// The name of the section that stands out on the line of the song.
    private var sectionName: String { line.picture.sections[line.currentSection(at: position)].name }

    /// Returns a song with a marker with a name at the start of some bars.
    private static func song(markers: [Int: String]) -> Song {
        let bar: Int = TimeSignature.standard.ticksPerBar
        let last: Position = .init(ticks: ((markers.keys.max() ?? 0) + 1) * bar)
        return Song(
            file: Score(
                notes: [DrumNote(position: last, instrument: .kick, velocity: 100)],
                tempoChanges: [],
                meterChanges: [],
                markers: markers.map { index, name in
                    Marker(position: Position(ticks: index * bar), name: name)
                },
                source: .unknown
            ),
            placement: .unmeasured,
            audioDuration: nil,
            edits: .unchanged
        )
    }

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

    @Test("[SR-daf96f/AK-nhs7] names the section that plays and counts its bars")
    func countsBars() {
        let places: [(Int, String)] = [
            (4, "Intro 4 / 4"), (5, "Verse 1 / 8"), (10, "Verse 6 / 8"), (44, "Outro 4 / 4")
        ]
        for (bar, text): (Int, String) in places {
            go(toBar: bar)
            #expect("\(sectionName) \(line.bar(at: position) ?? "")" == text)
        }
    }

    @Test(
        "[SR-daf96f/AK-zmft] names the section of the loop while another one plays, and shows no bar of that one",
        arguments: [(PracticeAction.selectSection(1), "1 / 8"), (.loopBars(10..<14), "7 / 8")])
    func hidesBarOfOtherSection(action: PracticeAction, bar: String) {
        rehearsal.model.send(action)
        #expect(line.bar(at: position) == bar)

        let other: Position = rehearsal.bars(20, to: 20).lowerBound
        #expect(line.picture.sections[line.currentSection(at: other)].name == "Verse")
        #expect(line.bar(at: other) == nil)
    }

    @Test("[SR-29f155/AK-qtkw] names a bar by its number in the section, a section by its name, and a fill")
    func namesBarsOfSong() {
        let captions: [String] = rehearsal.model.picture.song.measures.compactMap(\.caption)

        #expect(captions.prefix(5) == ["Intro", "2", "3", "4 Fill", "Verse"])
    }

    @Test("[SR-f0ccb0/AK-t27n] gives each section a name of its own, also if a marker has a number already")
    func namesSections() {
        let song: Song = Self.song(markers: [0: "Verse", 1: "Verse", 2: "Verse 2", 3: "Chorus"])

        #expect(song.sections.map(song.name) == ["Verse 1", "Verse 3", "Verse 2", "Chorus"])
    }

    @Test("[SR-f0ccb0/AK-pv2w] names a section without a marker after its place in the song")
    func namesSectionWithoutMarker() {
        let song: Song = Self.song(markers: [2: "Verse"])

        #expect(song.sections.map(song.name) == ["Part 1", "Verse"])
    }

    @Test("[SR-efe3d4/AK-bg4g] shows a number of bars for as long as the finger changes it, and no longer")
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
