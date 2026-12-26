import Notation
import PracticeCore
import Testing
import UIKit

@testable import ShedLoop

/// Checks what stands on the stage while the song plays, and how the stage takes the keys of a pedal.
@Suite("Notes view")
struct NotesViewTests {
    /// The time between two frames.
    private static let interval: TimeInterval = 1.0 / 120

    /// The song that the test practices.
    private let rehearsal: Rehearsal = .init()

    /// Lays the notes of the song out on the stage of an upright iPhone.
    private func makeStage() -> NotesView {
        let width: CGFloat = 412
        let height: CGFloat = 480
        let view: NotesView = .init()
        view.frame = CGRect(x: 0, y: 0, width: width, height: height)
        view.content = rehearsal.model.notes
        view.layoutIfNeeded()
        return view
    }

    /// Returns the times of the rows that a person sees on the stage.
    private func visibleRows(of view: NotesView) -> [Range<Double>] {
        view.subviews.compactMap { child in child as? RowView }
            .filter { row in !row.isHidden && row.frame.intersects(view.bounds) }
            .compactMap(\.canvas?.row.range)
    }

    @Test(
        "[SR-d8d41f/AK-qxhn] puts the next row in the place of the one that is played",
        arguments: [true, false])
    func turnsRow(hasMotion: Bool) throws {
        let view: NotesView = makeStage()
        view.hasMotion = hasMotion
        let bars: [Range<Double>] = rehearsal.model.session.song.practiceBars.map(\.range.sixteenths)
        let start: Double = bars[2].lowerBound
        #expect(visibleRows(of: view) == [bars[0].lowerBound..<bars[1].upperBound])

        // The third bar starts half a second after the first frame.
        for frame: Int in 0...120 {
            let time: TimeInterval = .init(frame) * Self.interval
            let position: Double = start + (time - 0.5) * 8
            let place: PracticeCore.Position = .init(sixteenths: position)
            let moment: Moment = .init(phase: .playing, position: place, finishedRounds: 0, round: nil)
            view.follow = { _ in moment }
            view.showFrame(at: time, after: Self.interval)
        }

        #expect(visibleRows(of: view).count == 1)
        #expect(try #require(visibleRows(of: view).first).contains(start))
    }

    @Test("[SR-4f42f3/AK-ykyr] marks a crash after a snare")
    func marksCrash() throws {
        let picture: SongPicture = rehearsal.model.picture
        let bar: BarThumbnail = try #require(
            BarThumbnail.all(of: picture.measures, score: picture.score, fills: picture.fills).first
        )
        guard case .fill(let outline, let tint) = bar.marks(width: 100, height: 100, number: 1).first else {
            Issue.record("The first bar has no hits.")
            return
        }
        let layer: MarkLayer = .init()
        // A snare is a filled shape, and a crash is a line.
        layer.show([.fill(outline, tint)])
        layer.show([.stroke(outline, tint, width: 1)])

        let shapes: [CAShapeLayer] = try #require(layer.sublayers)
            .compactMap { shape in shape as? CAShapeLayer }
        #expect(shapes.count == 1)
        #expect(shapes.first?.isHidden == false)
        #expect(shapes.first?.fillColor == nil)
        #expect(shapes.first?.strokeColor != nil)
    }

    /// Sends a key of a pedal to a view.
    private func press(_ input: String, on view: PedalView) throws {
        let command: UIKeyCommand = try #require(
            view.keyCommands?.first { command in command.input == input })
        unsafe view.perform(command.action, with: command)
    }

    @Test("[SR-c98503/AK-rtqq] starts the song with the space bar")
    func startsWithPedal() throws {
        let view: NotesView = .init()
        view.pressed = { gesture in rehearsal.model.handle(gesture) }

        try press(" ", on: view)

        #expect(rehearsal.model.session.isPlaying)
    }

    @Test("[SR-c98503/AK-qq03] goes to the next place on the notes and in the overview")
    func goesOnWithPedal() throws {
        for view: PedalView in [NotesView(), OverviewView()] {
            let old: PracticeCore.Position = rehearsal.model.session.position
            view.pressed = { gesture in rehearsal.model.handle(gesture) }

            try press(UIKeyCommand.inputRightArrow, on: view)

            #expect(rehearsal.model.session.position > old)
        }
    }

    @Test("[SR-c98503/AK-gvm9] takes a key that stays down only once")
    func takesKeyOnce() throws {
        let commands: [UIKeyCommand] = try #require(NotesView().keyCommands)

        #expect(commands.allSatisfy { command in command.repeatBehavior == .nonRepeatable })
    }
}
