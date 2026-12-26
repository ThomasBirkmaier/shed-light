import CoreGraphics
import PracticeCore
import Testing

@testable import ShedLoop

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
        table.model.send(.setStage(.song))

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

        table.send(.setStage(.song))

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

    @Test("[SR-381791/AK-c4ts] flows through a section that would be too small as a whole")
    func flowsInSection() {
        table.send(.selectSection(1), .togglePlayback)
        #expect(table.session.loopBars == 4..<12)
        #expect(isWhole)

        let small: PracticeTable = .init(.small)
        small.send(.selectSection(1), .togglePlayback)
        #expect(small.camera.window.length < 64)
        #expect(abs(small.sticks.notes - small.notes.stickPlace) < 0.001)

        small.send(.loopBars(4..<12))
        #expect(small.camera.window.length > 128)
    }
}
