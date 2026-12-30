import CoreGraphics
import PracticeCore
import Testing

@testable import ShedLight

/// Checks that a tap starts and stops the song, and that a second one starts it from the beginning.
@Suite("Taps")
struct TapTests {
    /// A place on the notes, away from the line above them.
    private static let place: CGPoint = .init(x: 200, y: 200)

    /// The notes of the song that comes with the app.
    private let table: PracticeTable = .init(.upright)

    @Test("[SR-f00c2c/AK-jwhw] starts the song at the first tap and stops it where the drummer heard it")
    func startsAndStops() {
        table.tap(table.notes, at: Self.place)
        #expect(table.session.isPlaying)

        table.run(for: 1)
        let heard: PracticeCore.Position = table.model.place
        table.tap(table.notes, at: Self.place)

        #expect(!table.session.isPlaying)
        #expect(heard > .zero)
        #expect(abs(table.model.place.sixteenths - heard.sixteenths) < 0.2)
    }

    @Test("[SR-f00c2c/AK-yvxk] plays a loop from its start after two quick taps", arguments: [0.05, 0.3])
    func startsOver(pause: Double) {
        table.send(.loopBars(2..<5), .togglePlayback)
        let start: PracticeCore.Position = table.session.loop.lowerBound
        #expect(table.model.place.sixteenths > start.sixteenths + 4)

        table.tap(table.notes, at: Self.place)
        table.run(for: pause)
        table.tap(table.notes, at: Self.place)

        #expect(table.session.isPlaying)
        #expect(table.model.place.sixteenths < start.sixteenths + 0.5)
    }

    @Test("[SR-f00c2c/AK-yvxk] plays on where the loop stopped after two slow taps")
    func goesOn() {
        table.send(.loopBars(2..<5), .togglePlayback)
        table.tap(table.notes, at: Self.place)
        let stopped: PracticeCore.Position = table.model.place
        #expect(stopped.sixteenths > table.session.loop.lowerBound.sixteenths + 4)

        table.run(for: 0.35)
        table.tap(table.notes, at: Self.place)

        #expect(table.session.isPlaying)
        #expect(abs(table.model.place.sixteenths - stopped.sixteenths) < 0.5)
    }

    @Test("[SR-f00c2c/AK-vywm] takes a third quick tap as a new one")
    func takesThirdTap() {
        table.send(.goTo(table.song.practiceBars[9].range.lowerBound))

        table.tap(table.notes, at: Self.place)
        table.tap(table.notes, at: Self.place)
        #expect(table.session.isPlaying)
        #expect(table.model.place.sixteenths < 1)

        table.tap(table.notes, at: Self.place)
        #expect(!table.session.isPlaying)
    }

    @Test("[SR-c1ab85/AK-b8zr] starts the song from its beginning at its end")
    func startsAtEnd() {
        let end: Double = table.song.end.sixteenths
        table.send(.goTo(PracticeCore.Position(sixteenths: end - 0.02)))

        table.tap(table.notes, at: Self.place)
        table.run(for: 0.5)

        #expect(table.session.isPlaying)
        #expect(table.model.place.sixteenths < 16)
    }
}
