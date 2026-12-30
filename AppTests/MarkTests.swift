import CoreGraphics
import PracticeCore
import Testing

@testable import ShedLight

/// Checks how a finger on the line above the notes marks bars and changes a loop.
@Suite("Marking bars")
struct MarkTests {
    /// The height of the line above the notes.
    private static let height: Double = 16

    /// The notes of the song that comes with the app.
    private let table: PracticeTable = .init(.upright)

    /// Moves a finger on the line from one place to another; it stays down.
    private func pull(from start: Double, to end: Double) {
        let point: CGPoint = .init(x: start, y: Self.height)
        table.press(table.notes, at: point)
        table.move(table.notes, from: point, by: CGSize(width: end - start, height: 0), for: 0.2)
    }

    @Test(
        "[SR-2fc49c/AK-hvdy] marks the bars under the finger, in both directions", arguments: [(2, 3), (3, 2)]
    )
    func marks(first: Int, last: Int) {
        pull(from: table.noteX(ofBar: first), to: table.noteX(ofBar: last))
        #expect(table.model.shown.loopBars == 1..<3)
        #expect(table.session.stage == .song)

        table.lift(table.notes)

        #expect(table.session.stage == .marking)
        #expect(table.session.loopBars == 1..<3)
    }

    @Test("[SR-efe3d4/AK-bg4g] shows how many bars the finger marked")
    func countsBars() throws {
        pull(from: table.noteX(ofBar: 1), to: table.noteX(ofBar: 3))
        let bubble: Bubble = try #require(table.model.bubble.bubble)
        #expect(bubble.value == "3")
        #expect(bubble.name == "bars")
        #expect(table.tickCount == 3)

        table.lift(table.notes)
        #expect(table.model.bubble.bubble == nil)
    }

    @Test("[SR-341591/AK-mv6m] moves one end of a loop and keeps the other")
    func movesEnd() {
        table.send(.loopBars(1..<3))
        let loop: Range<Double> = table.session.loop.sixteenths

        pull(from: table.camera.x(of: loop.lowerBound), to: table.noteX(ofBar: 3))
        table.lift(table.notes)
        #expect(table.session.loopBars == 2..<3)

        table.run(for: 1)
        pull(from: table.camera.x(of: loop.upperBound), to: table.camera.x(of: loop.upperBound) + 24)
        table.lift(table.notes)
        #expect(table.session.loopBars == 2..<4)
    }

    @Test(
        "[SR-341591/AK-cp32] changes nothing if the finger brings an end back to where it was",
        arguments: [true, false]
    )
    func bringsEndBack(isSection: Bool) {
        // Smaller notes, so that the end of the section is in view.
        table.pinch(table.notes, at: CGPoint(x: 200, y: 200), distance: 200, by: 0.3)
        table.send(isSection ? .selectSection(1) : .loopBars(1..<3))
        let session: PracticeSession = table.session
        let end: Double = table.camera.x(of: session.loop.sixteenths.upperBound)
        pull(from: end, to: end + 24)
        #expect(table.model.shown.loopBars != session.loopBars)

        var place: CGPoint = .init(x: end + 24, y: Self.height)
        for _: Int in 0..<80 where table.model.shown.loopBars != session.loopBars {
            table.move(table.notes, from: place, by: CGSize(width: -2, height: 0), for: 0.05)
            place.x -= 2
        }
        table.lift(table.notes)

        #expect(table.session.loopBars == session.loopBars)
        #expect(table.session == session)
        #expect(table.model.shown == session)
    }

    @Test("[SR-f96a21/AK-jn31] lets go of a loop with a tap and plays on")
    func letsGo() {
        table.send(.loopBars(1..<3), .togglePlayback)
        let place: PracticeCore.Position = table.model.place

        table.tap(table.notes, at: CGPoint(x: table.noteX(ofBar: 2), y: Self.height))

        #expect(table.session.stage == .song)
        #expect(table.session.isPlaying)
        #expect(table.model.place > place)
        #expect(table.model.place.sixteenths < place.sixteenths + 1)
    }

    @Test("[SR-2fc49c/AK-j6wd] takes an end that the finger misses by some points")
    func missesEnd() {
        table.send(.loopBars(2..<4))
        let start: Double = table.camera.x(of: 32)

        pull(from: start - 40, to: start - 60)
        table.lift(table.notes)

        #expect(table.session.loopBars == 1..<4)
    }

    @Test("[SR-2fc49c/AK-vb3m] takes the end on the side to which the finger goes if the loop is short")
    func takesEndByDirection() {
        table.send(.goTo(.zero))
        table.showWholeSong()
        table.send(.loopBars(20..<22))
        table.showWholeSong()
        let middle: Double = table.camera.x(of: 21 * 16)
        #expect(table.camera.x(of: 22 * 16) - table.camera.x(of: 20 * 16) < 22)

        pull(from: middle, to: middle - 60)
        #expect(table.model.shown.loopBars.lowerBound < 20)
        #expect(table.model.shown.loopBars.upperBound == 22)
        table.lift(table.notes)
        table.send(.loopBars(20..<22))
        table.showWholeSong()

        pull(from: middle, to: middle + 60)
        #expect(table.model.shown.loopBars.lowerBound == 20)
        #expect(table.model.shown.loopBars.upperBound > 22)
        table.notes.cancel()
    }

    @Test("[SR-2fc49c/AK-c8nh] keeps the loop if a finger moves away from its ends")
    func ignoresMiddle() {
        table.send(.loopBars(1..<4))
        let session: PracticeSession = table.session
        let middle: Double = table.noteX(ofBar: 3)

        pull(from: middle, to: middle + 90)
        #expect(table.model.shown == session)
        table.lift(table.notes)

        #expect(table.session == session)
    }

    @Test(
        "[SR-f96a21/AK-jn31] brings the loop back with another tap",
        arguments: [PracticeAction.loopBars(1..<3), .selectSection(1)]
    )
    func bringsBack(action: PracticeAction) {
        table.send(action, .togglePlayback)
        table.run(for: 1)
        let old: PracticeSession = table.session
        let middle: CGPoint = .init(x: 200, y: Self.height)

        table.tap(table.notes, at: middle)
        #expect(table.session.stage == .song)
        #expect(table.session.restingLoops.map(\.range) == [old.loop.sixteenths])
        #expect(table.model.lineScene.restingLoops == table.session.restingLoops)
        table.run(for: 1)
        table.tap(table.notes, at: middle)

        #expect(table.session.stage == old.stage)
        #expect(table.session.loopBars == old.loopBars)
        #expect(table.session.isPlaying)
        #expect(table.session.restingLoops.isEmpty)
    }

    @Test("[SR-e4208d/AK-r7pd] lets no bar step back after the release of a loop")
    func releasesBars() {
        table.send(.loopBars(1..<3), .releaseLoop)

        let scene: NotesCamera.Scene = table.model.follow(at: table.rehearsal.clock.time).scene

        // The bars beside a loop step back, and those beside a loop that rests do not.
        #expect(scene.loop == nil)
        #expect(scene.restingLoops.map(\.range) == [16..<48])
    }

    @Test("[SR-2fc49c/AK-n4yk] marks other bars while a loop rests, or takes its ends")
    func marksBesideRestingLoop() {
        table.send(.loopBars(0..<2), .releaseLoop)
        table.run(for: 1)
        pull(from: table.camera.x(of: 32), to: table.camera.x(of: 32) + 24)
        table.lift(table.notes)
        #expect(table.session.loopBars == 0..<3)

        table.send(.loopBars(0..<1), .releaseLoop)
        table.run(for: 1)
        pull(from: table.noteX(ofBar: 3), to: table.noteX(ofBar: 2))
        table.lift(table.notes)
        #expect(table.session.loopBars == 1..<3)
    }

    @Test("[SR-f96a21/AK-r61g] shows marked bars that wait above the line of a section, and brings them back")
    func waitsForSection() {
        table.send(.loopBars(1..<3), .selectSection(0))
        table.run(for: 1)
        #expect(table.session.loopBars == 0..<4)
        let waiting: RestingLoop = .init(range: 16..<48, isMarking: true, isLifted: true, isWaiting: true)
        #expect(table.session.restingLoops == [waiting])

        table.tap(table.notes, at: CGPoint(x: 200, y: Self.height))

        #expect(table.session.stage == .marking)
        #expect(table.session.loopBars == 1..<3)
    }

    @Test("[SR-2fc49c/AK-z5hd] marks bars while a section repeats, also with one of the ends")
    func marksBesideSection() {
        table.send(.loopBars(1..<3), .selectSection(0))
        table.run(for: 1)
        pull(from: table.camera.x(of: 48), to: table.camera.x(of: 32))
        table.lift(table.notes)
        #expect(table.session.stage == .marking)
        #expect(table.session.loopBars == 1..<2)

        table.send(.selectSection(0))
        table.run(for: 1)
        pull(from: table.camera.x(of: 0), to: table.camera.x(of: 16))
        table.lift(table.notes)
        #expect(table.session.stage == .marking)
        #expect(table.session.loopBars == 1..<4)

        table.send(.loopBars(0..<1), .selectSection(0))
        table.run(for: 1)
        pull(from: table.camera.x(of: 40), to: table.camera.x(of: 36))
        table.lift(table.notes)
        #expect(table.session.stage == .marking)
        #expect(table.session.loopBars == 2..<3)
    }

    @Test("[SR-619df8/AK-vfqn] keeps the place in silence when an end of the marked bars moves")
    func keepsPlace() {
        table.send(.loopBars(1..<3), .togglePlayback)
        table.run(for: 1)
        table.send(.togglePlayback)
        let place: PracticeCore.Position = table.session.position
        #expect(place.sixteenths > 17)

        pull(from: table.camera.x(of: 48), to: table.camera.x(of: 32))
        table.lift(table.notes)

        #expect(table.session.loopBars == 1..<2)
        #expect(table.session.position == place)
    }

    @Test("[SR-f96a21/AK-pwsd] goes to the bar of a tap if there is no loop")
    func goesToBar() {
        table.tap(table.notes, at: CGPoint(x: table.noteX(ofBar: 3), y: Self.height))

        #expect(table.session.position == table.song.practiceBars[2].range.lowerBound)
        #expect(!table.session.isPlaying)
    }

    @Test("[SR-341591/AK-hzvh] grows a loop whose end rests at the edge of the view, and shows all of it")
    func growsAtEdge() {
        pull(from: table.noteX(ofBar: 2), to: 422)
        table.run(for: 0.2)
        let count: Int = table.model.shown.loopBars.count
        #expect(count <= 3)

        table.run(for: 2)
        let bars: Range<Int> = table.model.shown.loopBars
        #expect(bars.lowerBound == 1)
        #expect(bars.count > count + 2)
        #expect(table.camera.x(of: 16) > 0)
        #expect(table.camera.x(of: Double(bars.upperBound) * 16) < 412)

        table.lift(table.notes)
        table.run(for: 1)
        #expect(table.session.loopBars == bars)
    }

    @Test("[SR-341591/AK-qnpj] forgets the marked bars if something else takes the touch away")
    func forgets() {
        table.send(.loopBars(1..<4))
        pull(from: table.camera.x(of: 16), to: table.noteX(ofBar: 3))
        #expect(table.model.shown.loopBars == 2..<4)

        table.notes.cancel()
        table.run(for: 1)

        #expect(table.model.shown.loopBars == 1..<4)
        #expect(table.session.loopBars == 1..<4)
    }

    @Test("[SR-341591/AK-d50t] plays on while a finger marks other bars")
    func playsOn() {
        table.send(.loopBars(1..<4), .togglePlayback)
        let place: PracticeCore.Position = table.model.place

        pull(from: table.camera.x(of: 64), to: table.noteX(ofBar: 3))
        table.run(for: 0.2)

        #expect(table.model.place > place)
        #expect(table.session.loopBars == 1..<4)
        table.lift(table.notes)
        #expect(table.session.loopBars == 1..<3)
        #expect(table.session.isPlaying)
    }
}
