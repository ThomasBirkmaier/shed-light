import PracticeCore
import Testing

@testable import ShedLight

/// Checks what the small picture of the song does for a drummer who does not see it.
@Suite("Line of the song with VoiceOver")
struct SongLineVoiceOverTests {
    /// The line of the song that comes with the app, whose verse has the bars 5 to 12.
    private let table: PracticeTable = .init(.upright)

    @Test("[SR-c677fe/AK-d7w5] loops the section that VoiceOver names, wherever it lies, and lets go of it")
    func activatesPresentSection() {
        table.send(.goTo(table.song.practiceBars[1].range.lowerBound))
        table.line.tapPresentSection()
        table.run(for: 1)
        #expect(table.session.stage == .section)
        #expect(table.session.loopBars == 0..<4)
        // The middle of the line, where VoiceOver would tap, belongs to another section.
        #expect(!table.session.loop.sixteenths.contains(table.lineCamera.place(atX: 200)))

        table.line.tapPresentSection()
        #expect(table.session.stage == .song)

        table.send(.goTo(table.song.practiceBars[5].range.lowerBound))
        table.line.tapPresentSection()
        #expect(table.session.loopBars == 4..<12)
    }

    @Test("tells whether a double tap loops the section or ends the loop")
    func hintsAtAction() {
        let ending: String = "Double-tap to stop looping this section."
        #expect(!PracticeWording(session: table.session).lineHint.contains(ending))

        table.line.tapPresentSection()
        #expect(PracticeWording(session: table.session).lineHint.contains(ending))
        table.run(for: 1)

        table.line.tapPresentSection()
        #expect(!PracticeWording(session: table.session).lineHint.contains(ending))
    }
}
