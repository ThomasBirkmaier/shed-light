import Notation
import PracticeCore
import Testing
import UIKit

@testable import ShedLight

/// Checks what stands on the stage, and how the screen takes the keys of a pedal.
@Suite("Notes view")
struct NotesViewTests {
    /// The song that the test practices.
    private let rehearsal: Rehearsal = .init()

    @Test("draws a crash as a line where a snare was filled before")
    func marksCrash() throws {
        let miniature: [Mark] = rehearsal.model.picture.miniature.hits(
            ofBars: 0..<1, step: 2.5, height: 80
        )
        let found: (Outline, Tint)? = miniature.lazy.compactMap { mark in
            guard case .fill(let outline, let tint) = mark else {
                return nil
            }
            return (outline, tint)
        }.first
        let (outline, tint): (Outline, Tint) = try #require(found)
        let layer: MarkLayer = .init()
        // A snare is a filled shape, and a crash is a line.
        layer.show([.fill(outline, tint)], in: .dark)
        layer.show([.stroke(outline, tint, width: 1)], in: .dark)

        let shapes: [CAShapeLayer] = try #require(layer.sublayers)
            .compactMap { shape in shape as? CAShapeLayer }
        #expect(shapes.count == 1)
        #expect(shapes.first?.isHidden == false)
        #expect(shapes.first?.fillColor == nil)
        #expect(shapes.first?.strokeColor != nil)
    }

    @Test(
        "[SR-491bad/AK-t8n1] puts names of sections that do not fit side by side on two heights",
        arguments: [(8.0, 1), (0.6, 2)])
    func separatesNames(scale: Double, heightCount: Int) {
        let view: SectionNames = .init()
        view.frame = CGRect(x: 0, y: 0, width: 420, height: 400)
        view.setSections(of: rehearsal.model.picture)

        view.place(below: 0) { time in time * scale }

        let shown: [UIView] = view.subviews.filter { name in !name.isHidden }
        #expect(Set(shown.map(\.frame.minY)).count == heightCount)
        for (index, name): (Int, UIView) in shown.enumerated() {
            #expect(!shown.dropFirst(index + 1).contains { other in other.frame.intersects(name.frame) })
        }
    }

    @Test("[SR-f54f95/AK-v7mk] has room for each beat of a long count-in", arguments: [1, 10, 16])
    func showsWholeNumber(beat: Int) throws {
        let view: SignView = .init()
        view.place = SignPlace(from: 40, top: 0, height: 380, on: Stage(width: 420, height: 380))

        view.show(.count(beat), after: 0, hasMotion: false)

        let number: UILabel = try #require(view.subviews.lazy.compactMap { part in part as? UILabel }.first)
        #expect(!number.isHidden)
        #expect(number.intrinsicContentSize.width <= number.bounds.width)
    }

    @Test("[SR-79280c/AK-ty5t] plays on when the view of notes that still roll leaves the screen")
    func endsRollWithView() {
        let table: PracticeTable = .init(.upright)
        let view: FingerView = .init(fingers: table.notes)
        view.handle = { gesture in table.model.handle(gesture) }
        table.send(.togglePlayback)
        let start: CGPoint = .init(x: 200, y: 200)
        table.drag(table.notes, from: start, by: CGSize(width: -80, height: 0), for: 0.1, resting: 0)
        let place: PracticeCore.Position = table.model.place
        #expect(table.model.preview?.kind == .scrub)

        view.didMoveToWindow()

        #expect(table.model.preview == nil)
        #expect(table.session.isPlaying)
        #expect(table.model.place == place)
        #expect(table.rehearsal.player.moment(at: table.rehearsal.clock.time).phase == .playing)
    }

    /// Sends a key of a pedal to the screen.
    private func press(_ input: String) throws {
        let view: PedalView = .init()
        view.handle = { gesture in rehearsal.model.handle(gesture) }
        let command: UIKeyCommand = try #require(
            view.keyCommands?.first { command in command.input == input }
        )
        unsafe view.perform(command.action, with: command)
    }

    @Test("[SR-c98503/AK-rtqq] starts the song with the space bar")
    func startsWithPedal() throws {
        try press(" ")

        #expect(rehearsal.model.session.isPlaying)
    }

    @Test("[SR-c98503/AK-qq03] goes from a section that repeats to the next or the previous one")
    func changesSectionWithPedal() throws {
        let sections: [(key: String, section: Int)] = [
            (UIKeyCommand.inputRightArrow, 2), (UIKeyCommand.inputLeftArrow, 0),
            (UIKeyCommand.inputPageDown, 2), (UIKeyCommand.inputPageUp, 0)
        ]
        for (key, section): (String, Int) in sections {
            rehearsal.model.send(.selectSection(1))

            try press(key)

            #expect(rehearsal.model.session.stage == .section)
            #expect(rehearsal.model.session.sectionIndex == section)
        }
    }

    @Test("[SR-c98503/AK-yt6y] makes the song slower or faster by one step with the down or the up arrow")
    func changesTempoWithPedal() throws {
        #expect(rehearsal.model.session.beatsPerMinute == 112)

        try press(UIKeyCommand.inputDownArrow)
        #expect(rehearsal.model.session.beatsPerMinute == 105)

        try press(UIKeyCommand.inputUpArrow)
        #expect(rehearsal.model.session.beatsPerMinute == 112)
        try press(UIKeyCommand.inputUpArrow)
        #expect(rehearsal.model.session.beatsPerMinute == 115)
    }

    @Test("[SR-c98503/AK-gvm9] takes a key that stays down only once")
    func takesKeyOnce() throws {
        let commands: [UIKeyCommand] = try #require(PedalView().keyCommands)

        #expect(commands.allSatisfy { command in command.repeatBehavior == .nonRepeatable })
    }
}
