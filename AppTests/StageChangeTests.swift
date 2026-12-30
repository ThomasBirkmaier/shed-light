import CoreGraphics
import PracticeCore
import Testing

@testable import ShedLight

/// Checks the notes and the line of the song after something that no finger on them does.
@Suite("Notes after a change from outside")
struct StageChangeTests {
    /// Where a finger comes down on the line of the song.
    private static let place: CGPoint = .init(x: 200, y: 40)

    /// The notes and the line of the song on an iPhone.
    private let table: PracticeTable = .init(.small)

    @Test("[SR-79280c/AK-kwy0] lets the song play on when the system takes the finger from the song line")
    func playsOnWithoutFinger() {
        table.send(.togglePlayback)
        table.press(table.line, at: Self.place)
        table.move(table.line, from: Self.place, by: CGSize(width: -60, height: 0), for: 0.3)
        #expect(table.model.preview != nil)

        table.line.cancel()
        table.run(for: 0.1)

        #expect(table.model.preview == nil)
        #expect(table.playerPhase == .playing)
    }

    @Test("[SR-79280c/AK-cpjb] keeps the part in view that the drummer looks at when the iPhone turns")
    func keepsLook() {
        table.send(.loopBars(0..<2), .togglePlayback)
        table.drag(
            table.notes,
            from: Self.place,
            by: CGSize(width: -180, height: 0),
            for: 0.3,
            resting: 0.3
        )
        let old: Range<Double> = table.camera.window
        #expect(!old.contains(table.model.place.sixteenths))

        table.turn(to: .onItsSide)

        #expect(table.camera.window.contains((old.lowerBound + old.upperBound).half))
    }
}
