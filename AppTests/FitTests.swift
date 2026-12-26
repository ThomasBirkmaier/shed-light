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

    @Test("[SR-0f0615/AK-bn0c] keeps larger notes within the loop")
    func keepsLargeNotes() {
        table.send(.loopBars(4..<12))
        table.pinch(table.notes, at: Self.place, distance: 60, by: 4)
        let length: Double = table.camera.window.length

        table.send(.togglePlayback)

        #expect(abs(table.camera.window.length - length) < 0.001)
        #expect(table.camera.window.contains(table.model.place.sixteenths))
    }

    @Test("[SR-0f0615/AK-ryrg] does not move when the drummer lets go of a loop")
    func staysAfterLoop() {
        let usual: Double = table.camera.window.length
        table.send(.loopBars(4..<6), .togglePlayback)
        let window: Range<Double> = table.camera.window

        table.send(.setStage(.song))
        #expect(table.camera.window == window)

        table.run(for: 6)
        #expect(table.camera.window.lowerBound > window.lowerBound)
        #expect(table.camera.window.length == usual)
    }

    @Test("[SR-0f0615/AK-ryrg] has the usual size at once after a very long loop")
    func growsAfterLongLoop() {
        let usual: Double = table.camera.window.length
        table.send(.loopBars(4..<36))
        #expect(table.camera.window.length > usual * 4)

        table.send(.setStage(.song))

        #expect(table.camera.window.length == usual)
        #expect(table.camera.window.contains(table.model.place.sixteenths))
    }

    @Test("[SR-3652e2/AK-fm0h] shows the start of a loop at once when its next round starts")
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
    }

    @Test("[SR-3652e2/AK-nhkh] stands still until the last bar in view starts")
    func turns() {
        table.send(.togglePlayback)
        let window: Range<Double> = table.camera.window
        let bars: [PositionRange] = table.song.practiceBars.map(\.range)
        while table.model.place < bars[1].upperBound {
            #expect(table.camera.window == window)
            table.run(for: 0.05)
        }

        table.run(for: 1)

        #expect(table.camera.window.lowerBound >= bars[1].lowerBound.sixteenths)
    }
}
