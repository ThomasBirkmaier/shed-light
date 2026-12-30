import CoreGraphics
import PracticeCore
import Testing

@testable import ShedLight

/// Checks how the notes show the loop as a whole.
@Suite("Loop in view")
struct FitTests {
    /// A place on the notes, away from the line above them.
    private static let place: CGPoint = .init(x: 200, y: 200)

    /// The notes of the song that comes with the app.
    private let table: PracticeTable = .init(.upright)

    /// The bars that repeat.
    private var loop: Range<Double> { table.session.loop.sixteenths }

    /// Tells whether all bars of the loop are in view.
    private var isWhole: Bool {
        table.camera.window.lowerBound <= loop.lowerBound && table.camera.window.upperBound >= loop.upperBound
    }

    @Test("[SR-0f0615/AK-kv40] glides from a loop to a longer one")
    func glides() {
        table.send(.loopBars(4..<6))
        let start: Range<Double> = table.camera.window
        table.model.send(.loopBars(4..<12))

        table.run(for: 0.1)
        let way: Range<Double> = table.camera.window
        table.run(for: 1)

        #expect(way.length > start.length)
        #expect(way.length < table.camera.window.length)
        #expect(isWhole)
    }

    @Test("[SR-0f0615/AK-kv40] shows a longer loop at once if the drummer wants less motion")
    func jumps() {
        table.hasMotion = false
        table.send(.loopBars(4..<6))
        table.model.send(.loopBars(4..<12))

        table.run(for: 0.01)
        let first: Range<Double> = table.camera.window
        #expect(isWhole)

        table.run(for: 1)
        #expect(table.camera.window == first)
    }

    @Test("[SR-0f0615/AK-vq7w] shows the loop again at its start after a finger moved it out of view")
    func returnsAfterMove() {
        table.send(.loopBars(4..<7))
        for _: Int in 0..<3 {
            table.drag(
                table.notes, from: Self.place, by: CGSize(width: -190, height: 0), for: 0.4, resting: 0.2
            )
        }
        #expect(!isWhole)

        table.send(.togglePlayback)

        #expect(isWhole)
        #expect(!table.model.lineScene.isAside)
    }

    @Test("[SR-0f0615/AK-vq7w] shows only the loop again after the notes became smaller")
    func returnsAfterShrinking() {
        table.send(.loopBars(4..<7))
        let window: Range<Double> = table.camera.window
        table.pinch(table.notes, at: Self.place, distance: 200, by: 0.3)
        #expect(table.camera.window.length > window.length * 2)

        table.send(.togglePlayback)

        #expect(table.camera.window == window)
    }

    @Test("[SR-0f0615/AK-bn0c] shows all of the loop again after the notes became larger")
    func returnsAfterGrowing() {
        table.send(.loopBars(4..<12))
        let window: Range<Double> = table.camera.window
        table.pinch(table.notes, at: Self.place, distance: 60, by: 4)
        #expect(table.camera.window.length < window.length)

        table.send(.togglePlayback)

        #expect(table.camera.window == window)
    }

    @Test("[SR-0f0615/AK-ryrg] glides below the stick in the usual size when the drummer lets go of a loop")
    func returnsToSong() {
        let usual: Double = table.camera.window.length
        let stick: Double = table.sticks.notes
        table.send(.loopBars(4..<6))
        table.model.send(.releaseLoop)

        table.run(for: 0.1)
        #expect(table.camera.window.length < usual)
        #expect(table.sticks.notes < stick)
        table.run(for: 1)

        #expect(abs(table.camera.window.length - usual) < 0.001)
        #expect(abs(table.sticks.notes - stick) < 0.001)
    }

    @Test("[SR-0f0615/AK-ryrg] has the usual size again after a very long loop")
    func growsAfterLongLoop() {
        let usual: Double = table.camera.window.length
        table.send(.loopBars(4..<36))
        #expect(table.camera.window.length > usual * 4)

        table.send(.releaseLoop)

        #expect(abs(table.camera.window.length - usual) < 0.001)
        #expect(table.camera.window.contains(table.model.place.sixteenths))
    }

    @Test("[SR-381791/AK-fm0h] shows the start of a loop at once when its next round starts")
    func jumpsBack() {
        table.send(.loopBars(4..<12), .togglePlayback)
        table.pinch(table.notes, at: Self.place, distance: 60, by: 4)
        while table.model.place.sixteenths < loop.upperBound - 4 {
            table.run(for: 0.1)
        }
        #expect(!table.camera.window.contains(loop.lowerBound))
        while table.model.place.sixteenths > loop.upperBound - 8 {
            table.run(for: 0.01)
        }

        #expect(table.camera.window.contains(loop.lowerBound))
        #expect(abs(table.sticks.notes - table.notes.stickPlace) < 0.001)
    }

    @Test("[SR-381791/AK-nhkh] flows below the stick from the start of the song on", arguments: [false, true])
    func flows(isSmall: Bool) {
        let other: PracticeTable = .init(isSmall ? .small : .onItsSide)
        let length: Double = other.camera.window.length
        #expect(other.camera.window.lowerBound < 0)
        other.send(.togglePlayback)
        var last: Double = other.camera.window.lowerBound

        for _: Int in 0..<200 {
            other.run(for: 0.02)
            #expect(abs(other.sticks.notes - other.notes.stickPlace) < 0.001)
            #expect(other.camera.window.lowerBound > last)
            #expect(other.camera.window.lowerBound < last + 1)
            #expect(abs(other.camera.window.length - length) < 0.001)
            last = other.camera.window.lowerBound
        }
    }

    @Test("[SR-381791/AK-gw05] stands still while all of a loop is in view")
    func stands() {
        table.send(.loopBars(4..<7), .togglePlayback)
        let window: Range<Double> = table.camera.window
        let stick: Double = table.sticks.notes

        table.run(for: 1)

        #expect(table.camera.window == window)
        #expect(table.sticks.notes > stick + 20)
    }

    @Test("[SR-381791/AK-c4ts] flows through a section that has no room at the size of the notes")
    func flowsInSection() {
        table.send(.selectSection(1), .togglePlayback)
        #expect(table.session.loopBars == 4..<12)
        #expect(table.camera.window.length < 64)
        #expect(abs(table.sticks.notes - table.notes.stickPlace) < 0.001)

        table.pinch(table.notes, at: Self.place, distance: 200, by: 0.3)
        table.run(for: 0.5)
        let window: Range<Double> = table.camera.window
        #expect(isWhole)
        #expect(!table.model.lineScene.isAside)
        table.run(for: 1)
        #expect(table.camera.window == window)
    }

    @Test(
        "[SR-0f0615/AK-g7wd] keeps the size of the notes from section to section",
        arguments: [0.3, 1.5], [false, true])
    func keepsSize(factor: Double, isPlaying: Bool) {
        table.pinch(table.notes, at: Self.place, distance: 120, by: factor)
        if isPlaying {
            table.send(.togglePlayback)
        }
        let length: Double = table.camera.window.length

        for index: Int in [1, 2, 0, 1] {
            table.send(.selectSection(index))
            #expect(abs(table.camera.window.length - length) < 0.001, "\(index)")
            #expect(table.camera.window.contains(table.model.place.sixteenths), "\(index)")
        }
        table.send(.releaseLoop)
        #expect(abs(table.camera.window.length - length) < 0.001)
    }

    @Test(
        "[SR-0f0615/AK-g7wd] keeps the size that a finger gives the notes in a section",
        arguments: [false, true]
    )
    func keepsSizeOfSection(isPlaying: Bool) {
        table.send(.selectSection(1))
        if isPlaying {
            table.send(.togglePlayback)
        }
        table.pinch(table.notes, at: Self.place, distance: 200, by: 0.5)
        table.run(for: 1)
        let length: Double = table.camera.window.length

        table.send(.selectSection(2))
        #expect(abs(table.camera.window.length - length) < 0.001)

        table.send(.releaseLoop)
        #expect(abs(table.camera.window.length - length) < 0.001)
    }

    @Test(
        "[SR-0f0615/AK-c62q] keeps the size of the notes when the iPhone turns, compared with the usual one",
        arguments: [0.7, 1.4], [false, true])
    func keepsSizeAfterTurn(factor: Double, isSection: Bool) {
        table.pinch(table.notes, at: Self.place, distance: 120, by: factor)
        if isSection {
            table.send(.selectSection(1))
        }
        for placement: PracticeTable.Placement in [.upright, .onItsSide, .upright] {
            table.turn(to: placement)
            let usual: Double = PracticeTable(placement).camera.scale
            #expect(abs(table.camera.scale / usual - factor) < 0.001)
        }
    }

    @Test(
        "[SR-0f0615/AK-ryrg] goes back from marked bars to the size of the notes before",
        arguments: [false, true]
    )
    func forgetsSizeOfLoop(isSection: Bool) {
        table.pinch(table.notes, at: Self.place, distance: 200, by: 0.5)
        let length: Double = table.camera.window.length
        table.send(.loopBars(4..<6))
        #expect(table.camera.window.length < length / 2)
        table.pinch(table.notes, at: Self.place, distance: 120, by: 1.3)

        table.send(isSection ? .selectSection(1) : .releaseLoop)

        #expect(abs(table.camera.window.length - length) < 0.001)
    }
}
