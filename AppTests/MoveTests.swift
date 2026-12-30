import CoreGraphics
import PracticeCore
import Testing

@testable import ShedLight

/// Checks how a finger moves the notes.
@Suite("Moving the notes")
struct MoveTests {
    /// A place on the notes, away from the line above them.
    private static let place: CGPoint = .init(x: 200, y: 200)

    /// The notes of the song that comes with the app.
    private let table: PracticeTable = .init(.upright)

    /// Moves the notes with a finger that rests before it leaves.
    private func move(by way: Double) {
        table.drag(table.notes, from: Self.place, by: CGSize(width: way, height: 0), for: 0.5, resting: 0.2)
        table.run(for: 1)
    }

    /// Moves the notes with a finger that leaves them while it moves.
    private func throwNotes(by way: Double) {
        table.drag(table.notes, from: Self.place, by: CGSize(width: way, height: 0), for: 0.1, resting: 0)
    }

    @Test("[SR-79280c/AK-q421] moves the song with the finger, exactly and in silence")
    func movesSong() {
        table.send(.goTo(table.song.practiceBars[9].range.lowerBound))
        let start: Double = table.session.position.sixteenths
        let stick: Double = table.camera.x(of: start)

        move(by: -130)

        let moved: Double = table.session.position.sixteenths
        // The first four of fifty steps show the direction of the finger.
        #expect(abs(moved - start - 130 * 46 / 50 / table.camera.scale) < 0.02)
        #expect(abs(table.camera.x(of: moved) - stick) < 0.5)
        #expect(!table.session.isPlaying)
    }

    @Test("[SR-79280c/AK-z1t9] rolls on after a finger that leaves the notes while it moves")
    func rollsOn() {
        throwNotes(by: -80)
        let left: Double = table.model.place.sixteenths
        table.run(for: 0.3)
        let rolling: Double = table.model.place.sixteenths
        table.run(for: 3)
        let end: Double = table.model.place.sixteenths
        table.run(for: 1)

        #expect(rolling > left + 1)
        #expect(end > rolling)
        #expect(table.model.place.sixteenths == end)
        #expect(table.session.position.sixteenths == end)
    }

    @Test("[SR-79280c/AK-ty5t] keeps the place of notes that still move when another song opens")
    func keepsPlaceAtStop() {
        throwNotes(by: -80)
        table.run(for: 0.1)
        let reached: PracticeCore.Position = table.model.place
        #expect(reached > .zero)

        table.model.stop()

        #expect(table.session.position == reached)
        #expect(table.rehearsal.kept.session?.position == reached)
        #expect(!table.session.isPlaying)
    }

    @Test("[SR-79280c/AK-z1t9] stands still after a finger that rested")
    func standsAfterRest() {
        table.drag(table.notes, from: Self.place, by: CGSize(width: -80, height: 0), for: 0.1, resting: 0.3)
        let left: Double = table.model.place.sixteenths
        table.run(for: 1)

        #expect(table.model.place.sixteenths == left)
    }

    @Test("[SR-79280c/AK-r8gb] stops notes that roll with a tap that does not start the song")
    func stopsRoll() {
        throwNotes(by: -80)
        table.run(for: 0.1)
        table.tap(table.notes, at: Self.place)
        let stopped: Double = table.model.place.sixteenths
        table.run(for: 1)

        #expect(!table.session.isPlaying)
        #expect(table.model.place.sixteenths == stopped)
    }

    @Test("[SR-79280c/AK-r8gb] starts the song with a tap on notes that have almost come to rest")
    func startsAfterRoll() {
        throwNotes(by: -30)
        table.run(for: 0.9)
        table.tap(table.notes, at: Self.place)

        #expect(table.session.isPlaying)
    }

    @Test(
        "[SR-79280c/AK-kwy0] is silent while the notes of a playing song move, and goes on at the new place"
    )
    func goesOn() {
        table.send(.goTo(table.song.practiceBars[9].range.lowerBound), .togglePlayback)
        table.press(table.notes, at: Self.place)
        table.move(table.notes, from: Self.place, by: CGSize(width: 90, height: 0), for: 0.3)
        let left: Double = table.model.place.sixteenths
        table.run(for: 0.5)
        #expect(table.model.place.sixteenths == left)
        #expect(table.session.isPlaying)
        #expect(table.playerPhase == .stopped)

        table.lift(table.notes)
        table.run(for: 0.5)

        #expect(table.playerPhase == .playing)
        #expect(table.model.place.sixteenths > left + 1)
        #expect(table.model.place.sixteenths < left + 8)
    }

    @Test("[SR-79280c/AK-nf62] only looks around while a loop repeats")
    func looksAround() {
        table.send(.loopBars(2..<5))
        let session: PracticeSession = table.session
        let window: Range<Double> = table.camera.window

        move(by: -200)

        #expect(table.session == session)
        #expect(table.camera.window.lowerBound > window.lowerBound + 4)
        #expect(table.model.lineScene.isAside)
    }

    @Test("[SR-c9317b/AK-bf8y] lets the loop and the part that the drummer looks at stand out in small")
    func showsLoopAndPartAside() {
        table.send(.loopBars(2..<5))
        #expect(table.lineCamera.motion.loop == 32..<80)
        #expect(!table.model.lineScene.isAside)

        move(by: -200)

        #expect(table.lineCamera.motion.loop == 32..<80)
        #expect(table.model.lineScene.isAside)
        #expect(table.model.lineScene.notes == table.camera.window)
    }

    @Test("[SR-79280c/AK-nf62] lets a loop play on while the drummer looks around")
    func playsOn() {
        table.send(.loopBars(2..<5), .togglePlayback)
        let window: Range<Double> = table.camera.window
        let start: Double = table.model.place.sixteenths
        let time: Double = table.rehearsal.clock.time

        move(by: -200)

        let passed: Double = (table.rehearsal.clock.time - time) * Double(table.session.beatsPerMinute) / 15
        #expect(passed > 10)
        #expect(abs(table.model.place.sixteenths - start - passed) < 0.1)
        #expect(table.playerPhase == .playing)
        #expect(table.session.loopBars == 2..<5)
        #expect(table.camera.window.lowerBound > window.lowerBound + 4)
    }

    @Test("[SR-79280c/AK-tww5] follows a loop again after its place came back into view")
    func followsAgain() {
        table.send(.loopBars(4..<20), .togglePlayback)
        // Larger notes than those that show the whole loop, so that the notes have to move on.
        table.pinch(table.notes, at: Self.place, distance: 60, by: 4)
        table.run(for: 1)
        move(by: -table.camera.scale * 16 * 6)
        #expect(!table.camera.window.contains(table.model.place.sixteenths))
        table.run(for: 2)
        #expect(!table.camera.window.contains(table.model.place.sixteenths))

        while !table.camera.window.contains(table.model.place.sixteenths) {
            move(by: 60)
        }
        table.run(for: 8)

        #expect(table.camera.window.contains(table.model.place.sixteenths))
    }

    @Test("[SR-79280c/AK-vqmf] moves the mark of the time over the whole song")
    func movesStick() {
        table.showWholeSong()
        #expect(table.camera.showsWholeSong)
        let old: Double = table.camera.x(of: table.model.place.sixteenths)

        move(by: 100)

        #expect(table.camera.showsWholeSong)
        #expect(abs(table.camera.x(of: table.model.place.sixteenths) - old - 100 * 45 / 50) < 0.5)
    }

    @Test("[SR-79280c/AK-z0hw] stands still at both ends of the song", arguments: [true, false])
    func stopsAtEnds(isPlaying: Bool) {
        if isPlaying {
            table.send(.togglePlayback)
        }
        for _: Int in 0..<40 {
            throwNotes(by: -180)
        }
        table.run(for: 4)
        #expect(table.song.end.sixteenths - table.model.place.sixteenths < 0.05)
        #expect(!table.session.isPlaying)

        for _: Int in 0..<40 {
            throwNotes(by: 180)
        }
        table.run(for: 4)
        #expect(table.model.place == .zero)
    }

    @Test("[SR-c1ab85/AK-xqvf] starts at the first bar after a finger moved a playing song to its end")
    func startsAfterEnd() {
        table.send(.togglePlayback)
        for _: Int in 0..<40 {
            throwNotes(by: -180)
        }
        table.run(for: 4)
        #expect(!table.session.isPlaying)
        #expect(table.song.isOver(at: table.model.place))

        table.tap(table.notes, at: Self.place)

        #expect(table.session.isPlaying)
        #expect(table.model.place.sixteenths < 1)
    }
}
