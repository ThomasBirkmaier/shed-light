import CoreGraphics
import PracticeCore
import Testing

@testable import ShedLoop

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

        #expect(table.session.stage == .bars)
        #expect(table.session.loopBars == 1..<3)
    }

    @Test("[SR-efe3d4/AK-bg4g] shows how many bars the finger marked")
    func countsBars() async throws {
        pull(from: table.noteX(ofBar: 1), to: table.noteX(ofBar: 3))
        let bubble: Bubble = try #require(table.model.bubble.bubble)
        #expect(bubble.value == "3")
        #expect(bubble.name == "bars")
        #expect(table.tickCount == 3)

        table.lift(table.notes)
        for _: Int in 0..<200 where table.model.bubble.bubble != nil {
            try await Task.sleep(for: .milliseconds(20))
        }

        #expect(table.model.bubble.bubble == nil)
    }

    @Test("[SR-2fc49c/AK-qxjf] moves one end of a loop and keeps the other")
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

    @Test("[SR-2fc49c/AK-s39d] lets go of a loop with a tap and plays on")
    func letsGo() {
        table.send(.loopBars(1..<3), .togglePlayback)
        let window: Range<Double> = table.camera.window
        let place: PracticeCore.Position = table.model.place

        table.tap(table.notes, at: CGPoint(x: table.noteX(ofBar: 2), y: Self.height))

        #expect(table.session.stage == .song)
        #expect(table.session.isPlaying)
        #expect(table.model.place > place)
        #expect(table.model.place.sixteenths < place.sixteenths + 1)
        #expect(table.camera.window == window)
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
        "[SR-2fc49c/AK-w5qe] brings the loop back with another tap",
        arguments: [PracticeAction.loopBars(1..<3), .selectSection(1), .setStage(.fill)]
    )
    func bringsBack(action: PracticeAction) {
        table.send(action, .togglePlayback)
        table.run(for: 1)
        let old: PracticeSession = table.session
        let middle: CGPoint = .init(x: 200, y: Self.height)

        table.tap(table.notes, at: middle)
        #expect(table.session.stage == .song)
        #expect(table.model.shownRestingLoop == old.loop)
        #expect(table.model.lineScene.restingLoop != nil)
        table.run(for: 1)
        table.tap(table.notes, at: middle)

        #expect(table.session.stage == old.stage)
        #expect(table.session.loopBars == old.loopBars)
        #expect(table.session.isPlaying)
        #expect(table.model.shownRestingLoop == nil)
    }

    @Test("[SR-2fc49c/AK-n4yk] marks other bars while a loop rests, or takes its ends")
    func marksBesideRestingLoop() {
        table.send(.loopBars(0..<2), .setStage(.song))
        table.run(for: 1)
        pull(from: table.camera.x(of: 32), to: table.noteX(ofBar: 3))
        table.lift(table.notes)
        #expect(table.session.loopBars == 0..<3)

        table.send(.loopBars(0..<1), .setStage(.song))
        table.run(for: 1)
        pull(from: table.noteX(ofBar: 3), to: table.noteX(ofBar: 2))
        table.lift(table.notes)
        #expect(table.session.loopBars == 1..<3)
    }

    @Test("[SR-2fc49c/AK-t2rf] forgets the loop that rests when the bars of the song change")
    func forgetsRestingLoop() throws {
        table.send(.loopBars(1..<3), .setStage(.song))
        #expect(table.model.shownRestingLoop != nil)

        table.send(.removeSpot(try #require(table.song.spots.first).id))

        #expect(table.model.shownRestingLoop == nil)
    }

    @Test("[SR-2fc49c/AK-g21x] goes to the bar of a tap if there is no loop")
    func goesToBar() {
        table.tap(table.notes, at: CGPoint(x: table.noteX(ofBar: 3), y: Self.height))

        #expect(table.session.position == table.song.practiceBars[2].range.lowerBound)
        #expect(!table.session.isPlaying)
    }

    @Test("[SR-341591/AK-hzvh] grows a loop whose end rests at the edge of the view, and shows all of it")
    func growsAtEdge() {
        pull(from: table.noteX(ofBar: 2), to: 396)
        table.run(for: 0.2)
        let count: Int = table.model.shown.loopBars.count
        #expect(count <= 3)

        table.run(for: 2)
        let bars: Range<Int> = table.model.shown.loopBars
        #expect(bars.lowerBound == 1)
        #expect(bars.count > count + 2)
        #expect(table.camera.x(of: 16) > 0)
        #expect(table.camera.x(of: Double(bars.upperBound - 1) * 16) < 396)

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
