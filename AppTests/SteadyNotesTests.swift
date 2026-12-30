import CoreGraphics
import PracticeCore
import Testing

@testable import ShedLight

/// Checks that nothing but a finger of the drummer changes the view of the notes in sections.
@Suite("Steady notes")
struct SteadyNotesTests {
    /// A place on the notes, away from the line above them.
    private static let place: CGPoint = .init(x: 200, y: 160)

    /// The notes of the song that comes with the app.
    private let table: PracticeTable = .init(.onItsSide)

    /// The bars that repeat.
    private var loop: Range<Double> { table.session.loop.sixteenths }

    @Test("[SR-0f0615/AK-g7wd] keeps notes of which only one bar has room")
    func keepsLargestSize() {
        table.pinch(table.notes, at: Self.place, distance: 40, by: 10)
        let length: Double = table.camera.window.length
        #expect(length == 16)

        table.send(.selectSection(1))
        #expect(abs(table.camera.window.length - length) < 0.001)

        table.send(.loopBars(4..<6), .releaseLoop)
        #expect(abs(table.camera.window.length - length) < 0.001)
    }

    @Test("[SR-0f0615/AK-y2rf] goes to a section although the notes still roll", arguments: [false, true])
    func endsRoll(isMarking: Bool) {
        table.send(isMarking ? .loopBars(20..<24) : .selectSection(2))
        table.drag(table.notes, from: Self.place, by: CGSize(width: -150, height: 0), for: 0.1, resting: 0)
        table.run(for: 0.05)

        table.send(.selectSection(1))

        #expect(table.camera.window.contains(loop.lowerBound))
        #expect(abs(table.sticks.notes - table.notes.stickPlace) < 0.001)
        #expect(!table.model.lineScene.isAside)
    }

    @Test(
        "[SR-0f0615/AK-y2rf] goes to the loop that the drummer starts although the notes still roll",
        arguments: [false, true])
    func startsWhileRolling(isMarking: Bool) {
        table.send(isMarking ? .loopBars(20..<24) : .selectSection(2))
        table.drag(table.notes, from: Self.place, by: CGSize(width: 600, height: 0), for: 0.1, resting: 0)
        table.run(for: 0.05)
        #expect(!table.camera.window.contains(table.model.place.sixteenths))

        table.send(.togglePlayback)

        for _: Int in 0..<2 {
            #expect(table.camera.window.contains(table.model.place.sixteenths))
            #expect(!table.model.lineScene.isAside)
            table.run(for: 1)
        }
    }

    @Test("[SR-79280c/AK-nf62] takes the notes of the first section where they are")
    func movesWithoutJump() {
        table.pinch(table.notes, at: Self.place, distance: 60, by: 2)
        table.send(.selectSection(0))
        let start: Double = table.camera.window.lowerBound
        #expect(start < 0)

        table.press(table.notes, at: Self.place)
        table.move(table.notes, from: Self.place, by: CGSize(width: -10, height: 0), for: 0.05)

        #expect(table.camera.window.lowerBound >= start)
        #expect(table.camera.window.lowerBound <= start + 10 / table.camera.scale)
        table.lift(table.notes)
    }

    @Test("[SR-d42de5/AK-c5mn] keeps the new size if the system takes the fingers away")
    func endsZoomAtInterruption() {
        table.send(.selectSection(1), .togglePlayback)
        table.press(table.notes, at: Self.place)
        table.move(table.notes, from: Self.place, by: CGSize(width: 0, height: -40), for: 0.2)
        let length: Double = table.camera.window.length

        table.notes.cancel()
        table.run(for: 1)

        #expect(abs(table.camera.window.length - length) < 0.001)
        #expect(abs(table.model.zoom - table.camera.zoom) < 0.001)
        #expect(abs(table.sticks.notes - table.notes.stickPlace) < 0.001)
    }

    @Test("[SR-d42de5/AK-sbs6] lets the notes of a section flow on below a finger that rests")
    func flowsBelowFinger() {
        table.send(.selectSection(1), .togglePlayback)
        table.press(table.notes, at: Self.place)
        table.move(table.notes, from: Self.place, by: CGSize(width: 0, height: -40), for: 0.2)
        let stick: Double = table.sticks.notes

        table.run(for: 1)
        #expect(abs(table.sticks.notes - stick) < 0.001)

        table.lift(table.notes)
    }

    @Test(
        "[SR-d42de5/AK-tnhs] keeps the notes under the finger in a long section that rests",
        arguments: [false, true]
    )
    func enlargesSection(afterLook: Bool) {
        let point: CGPoint = .init(x: 450, y: 160)
        table.send(.selectSection(1))
        if afterLook {
            table.drag(table.notes, from: point, by: CGSize(width: -60, height: 0), for: 0.3, resting: 0.3)
        }
        let time: Double = table.camera.position(atX: point.x)

        table.press(table.notes, at: point)
        table.move(table.notes, from: point, by: CGSize(width: 0, height: -60), for: 0.2)
        #expect(abs(table.camera.x(of: time) - point.x) < 1)
        table.lift(table.notes)
        table.run(for: 1)

        #expect(abs(table.camera.x(of: time) - point.x) < 1)
    }

    @Test("[SR-d42de5/AK-r6vk] keeps the size from before if a second finger ends a marking")
    func forgetsPull() {
        let length: Double = table.camera.window.length
        let line: CGPoint = .init(x: 300, y: 10)
        table.press(table.notes, at: line)
        table.move(table.notes, from: line, by: CGSize(width: 400, height: 0), for: 0.3)
        table.run(for: 2)
        #expect(table.camera.window.length > length * 1.2)

        table.notes.begin(2, at: CGPoint(x: 100, y: 160), time: table.rehearsal.clock.time)
        table.run(for: 0.02)
        table.notes.move(2, to: CGPoint(x: 101, y: 160), time: table.rehearsal.clock.time)
        table.notes.cancel()
        table.run(for: 1)

        #expect(abs(table.camera.window.length / length - 1) < 0.05)
        #expect(table.session.stage == .song)
    }

    @Test("[SR-902ca5/AK-m4cw] keeps the whole song in view in the size of each width")
    func keepsWholeSongInSections() {
        table.setWidth(880)
        table.showWholeSong()

        table.setWidth(700)
        table.send(.selectSection(1))
        #expect(table.camera.showsWholeSong)

        table.setWidth(880)
        table.send(.releaseLoop)
        #expect(table.camera.showsWholeSong)
    }

    @Test("[SR-902ca5/AK-z8tr] gives the largest notes their size back when the controls are gone")
    func keepsLargestNotes() {
        table.setWidth(880)
        table.pinch(table.notes, at: Self.place, distance: 40, by: 10)
        let scale: Double = table.camera.scale

        for width: Double in [800, 700, 800, 880] {
            table.setWidth(width)
        }

        #expect(abs(table.camera.scale - scale) < 0.001)
    }

    @Test("[SR-902ca5/AK-m4cw] keeps the whole song in view beside the controls, also with a section")
    func keepsWholeSong() {
        table.send(.selectSection(1))
        table.showWholeSong()
        #expect(table.camera.showsWholeSong)

        table.setWidth(500)

        #expect(table.camera.showsWholeSong)
    }
}
