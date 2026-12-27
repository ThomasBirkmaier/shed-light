import PracticeCore
import Testing

@testable import ShedLight

/// Checks how the notes and the line of the song give way to the controls beside them.
@Suite("Width of the notes")
struct WidthTests {
    /// The widths beside the closed and the open controls on a large iPhone, in points.
    private static let full: Double = 880
    private static let narrow: Double = 700

    /// The notes of the song that comes with the app.
    private let table: PracticeTable = .init(.onItsSide)

    /// Opens or closes the controls in small steps.
    private func change(from start: Double, to end: Double, check: () -> Void) {
        for step: Int in 0...20 {
            table.setWidth(start + (end - start) * Double(step) / 20)
            check()
        }
    }

    @Test("[SR-902ca5/AK-m4cw] keeps all bars of a loop in view in every step")
    func keepsLoop() {
        table.setWidth(Self.full)
        table.send(.loopBars(4..<12))
        let loop: Range<Double> = table.session.loop.sixteenths
        let window: Range<Double> = table.camera.window

        for (start, end): (Double, Double) in [(Self.full, Self.narrow), (Self.narrow, Self.full)] {
            change(from: start, to: end) {
                #expect(table.camera.window.lowerBound <= loop.lowerBound)
                #expect(table.camera.window.upperBound >= loop.upperBound)
            }
        }

        #expect(table.camera.window == window)
    }

    @Test("[SR-902ca5/AK-z8tr] keeps the size of the notes and the time below the stick in the whole song")
    func keepsSize() {
        table.setWidth(Self.full)
        table.send(.goTo(table.song.practiceBars[8].range.lowerBound))
        let window: Range<Double> = table.camera.window
        let scale: Double = table.camera.scale

        for (start, end): (Double, Double) in [(Self.full, Self.narrow), (Self.narrow, Self.full)] {
            change(from: start, to: end) {
                #expect(abs(table.sticks.notes - table.notes.stickPlace) < 1e-6)
                #expect(abs(table.camera.scale - scale) < 1e-9)
            }
        }

        #expect(abs(table.camera.window.lowerBound - window.lowerBound) < 1e-6)
        #expect(table.session.position == table.song.practiceBars[8].range.lowerBound)
    }

    @Test("[SR-902ca5/AK-z8tr] glides on to the next part of the song while the width changes")
    func glidesOn() {
        table.setWidth(Self.full)
        table.model.send(.goTo(table.song.practiceBars[20].range.lowerBound))
        table.run(for: 0.05)
        let way: Double = table.camera.window.lowerBound

        table.setWidth(Self.narrow)
        let next: Double = table.camera.window.lowerBound
        table.run(for: 1)

        #expect(way < next)
        #expect(next < table.camera.window.lowerBound)
        #expect(table.camera.window.contains(table.session.position.sixteenths))
    }

    @Test("[SR-902ca5/AK-m4cw] keeps the loop on the line of the song")
    func keepsLine() {
        table.send(.loopBars(4..<12))

        table.setWidth(Self.narrow)
        table.run(for: 1)

        let line: Range<Double> = table.lineCamera.x(of: table.session.loop.sixteenths)
        #expect(line.lowerBound > 0)
        #expect(line.upperBound < Self.narrow)
    }
}
