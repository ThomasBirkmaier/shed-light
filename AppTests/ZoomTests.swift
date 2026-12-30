import CoreGraphics
import PracticeCore
import Testing

@testable import ShedLight

/// Checks how fingers make the notes larger and smaller.
@Suite("Size of the notes")
struct ZoomTests {
    /// A place on the notes, away from the line above them.
    private static let place: CGPoint = .init(x: 300, y: 180)

    /// The notes of the song that comes with the app.
    private let table: PracticeTable = .init(.upright)

    /// Moves a finger up, or down if the way is negative.
    private func moveUp(by way: Double, on table: PracticeTable, from start: CGPoint) {
        table.drag(table.notes, from: start, by: CGSize(width: 0, height: -way), for: 0.3, resting: 0)
    }

    @Test(
        "[SR-d42de5/AK-sbs6] makes the notes 2.7 times larger around the mark of the time",
        arguments: [(PracticeTable.Placement.upright, 110.0), (.onItsSide, 75)])
    func enlarges(placement: PracticeTable.Placement, way: Double) {
        let other: PracticeTable = .init(placement)
        // Smaller notes first, because the notes cannot get larger than one bar.
        moveUp(by: -way, on: other, from: Self.place)
        other.send(.goTo(other.song.practiceBars[9].range.lowerBound))
        let time: Double = other.model.place.sixteenths
        let stick: Double = other.camera.x(of: time)
        let scale: Double = other.camera.scale

        moveUp(by: way, on: other, from: Self.place)

        // The direction of the finger is clear after 9 points, and it makes thirty steps.
        let lost: Double = (9 / way * 30).rounded(.up) / 30
        #expect(abs(other.camera.scale / scale - exp(1 - lost)) < 0.01)
        #expect(abs(other.camera.x(of: time) - stick) < 0.5)
        #expect(other.model.place.sixteenths == time)
    }

    @Test("[SR-d42de5/AK-xz25] shows the whole song after a finger moved down again and again")
    func showsWholeSong() {
        for _: Int in 0..<4 {
            moveUp(by: -150, on: table, from: Self.place)
        }

        #expect(table.camera.showsWholeSong)
        #expect(table.camera.window == 0..<table.song.end.sixteenths)
    }

    @Test("[SR-d42de5/AK-xz25] shows one bar after a finger moved up again and again")
    func showsOneBar() {
        for _: Int in 0..<4 {
            moveUp(by: 150, on: table, from: Self.place)
        }

        #expect(abs(table.camera.window.length - 16) < 0.001)
    }

    @Test("[SR-d42de5/AK-xz25] glides to the whole song if only a little of it is missing")
    func glidesToWholeSong() {
        table.showWholeSong()
        moveUp(by: 24, on: table, from: Self.place)
        #expect(!table.camera.showsWholeSong)

        table.run(for: 1)

        #expect(table.camera.showsWholeSong)
    }

    @Test("[SR-d42de5/AK-rn0r] moves the notes with a finger that only starts upwards")
    func turnsAside() {
        table.send(.goTo(table.song.practiceBars[9].range.lowerBound))
        let start: Double = table.session.position.sixteenths
        let scale: Double = table.camera.scale

        table.press(table.notes, at: Self.place)
        table.move(table.notes, from: Self.place, by: CGSize(width: 2, height: -20), for: 0.1)
        #expect(table.camera.scale > scale * 1.05)
        let next: CGPoint = .init(x: Self.place.x + 2, y: Self.place.y - 20)
        table.move(table.notes, from: next, by: CGSize(width: -120, height: -10), for: 0.3)
        table.run(for: 0.2)
        table.lift(table.notes)

        #expect(abs(table.camera.scale - scale) < 0.001)
        #expect(table.session.position.sixteenths > start + 3)
    }

    @Test("[SR-d42de5/AK-rn0r] keeps changing the size after a clear way up")
    func staysUpright() {
        table.press(table.notes, at: Self.place)
        table.move(table.notes, from: Self.place, by: CGSize(width: 0, height: -50), for: 0.2)
        let scale: Double = table.camera.scale
        let next: CGPoint = .init(x: Self.place.x, y: Self.place.y - 50)
        table.move(table.notes, from: next, by: CGSize(width: -200, height: 0), for: 0.3)
        table.lift(table.notes)

        #expect(table.camera.scale == scale)
        #expect(table.session.position == .zero)
    }

    @Test("[SR-d42de5/AK-tnhs] enlarges a loop that stands still around the finger")
    func enlargesLoop() {
        table.send(.loopBars(4..<12))
        let time: Double = table.camera.position(atX: Self.place.x)
        let scale: Double = table.camera.scale

        moveUp(by: 110, on: table, from: Self.place)

        #expect(table.camera.scale > scale * 2)
        #expect(abs(table.camera.x(of: time) - Self.place.x) < 0.5)
    }

    @Test("[SR-d42de5/AK-tnhs] enlarges the first section around the finger")
    func enlargesFirstSection() {
        moveUp(by: 60, on: table, from: Self.place)
        table.send(.selectSection(0))
        table.run(for: 1)
        #expect(table.camera.window.lowerBound < 0)
        let time: Double = table.camera.position(atX: Self.place.x)

        table.press(table.notes, at: Self.place)
        table.move(table.notes, from: Self.place, by: CGSize(width: 0, height: -40), for: 0.1)

        #expect(abs(table.camera.x(of: time) - Self.place.x) < 0.5)
        table.lift(table.notes)
    }

    @Test(
        "[SR-d42de5/AK-m1x7] opens a song with the size from before, unless its notes were too small",
        arguments: [(1.7, 1.7), (0.4, 0.4), (0.39, 1)])
    func opensWithSize(zoom: Double, opened: Double) {
        var settings: AppSettings = .standard
        settings.zoom = zoom
        #expect(settings.openingZoom == opened)
    }

    @Test("[SR-d42de5/AK-m1x7] tells the app the size that the drummer chose")
    func keepsSize() {
        table.pinch(table.notes, at: Self.place, distance: 200, by: 0.5)

        #expect(table.model.zoom == table.camera.zoom)
        #expect(abs(table.model.zoom - 0.5) < 0.05)
    }

    @Test("[SR-d42de5/AK-qr1r] makes the notes twice as large with two fingers and does not start the song")
    func pinches() {
        moveUp(by: -110, on: table, from: Self.place)
        let scale: Double = table.camera.scale

        table.pinch(table.notes, at: Self.place, distance: 80, by: 2)

        #expect(abs(table.camera.scale / scale - 2) < 0.001)
        #expect(!table.session.isPlaying)
    }

    @Test("[SR-d42de5/AK-yn7r] keeps the size when a third finger comes and one of the first two leaves")
    func changesFingers() {
        let notes: NotesSurface = table.notes
        for (finger, x): (Int, Double) in [(1, 200), (2, 260), (3, 400)] {
            notes.begin(finger, at: CGPoint(x: x, y: 200), time: 0)
        }
        let scale: Double = table.camera.scale

        notes.end(2, time: 0)
        notes.move(3, to: CGPoint(x: 400, y: 200), time: 0)
        #expect(abs(table.camera.scale / scale - 1) < 0.001)

        notes.move(3, to: CGPoint(x: 500, y: 200), time: 0)
        #expect(abs(table.camera.scale / scale - 1.5) < 0.001)
    }

    @Test("[SR-d42de5/AK-pw4c] returns to its start if the finger does", arguments: [1, 9, 42])
    func returnsToStart(bar: Int) {
        table.send(.goTo(table.song.practiceBars[bar].range.lowerBound))
        let window: Range<Double> = table.camera.window

        table.press(table.notes, at: Self.place)
        table.move(table.notes, from: Self.place, by: CGSize(width: 0, height: -10), for: 0.01)
        let first: Range<Double> = table.camera.window
        let next: CGPoint = .init(x: Self.place.x, y: Self.place.y - 10)
        table.move(table.notes, from: next, by: CGSize(width: 0, height: 250), for: 0.4)
        #expect(table.camera.window.length > window.length * 4)
        let last: CGPoint = .init(x: next.x, y: next.y + 250)
        table.move(table.notes, from: last, by: CGSize(width: 0, height: -250), for: 0.4)

        #expect(abs(table.camera.window.lowerBound - first.lowerBound) < 0.01)
        #expect(abs(table.camera.window.upperBound - first.upperBound) < 0.01)
        table.lift(table.notes)
    }

    @Test("[SR-d42de5/AK-dv7k] shows all of a loop that plays after the notes got smaller")
    func showsWholeLoop() {
        table.send(.loopBars(20..<24), .togglePlayback)
        let loop: Range<Double> = table.session.loop.sixteenths
        table.pinch(table.notes, at: Self.place, distance: 60, by: 3)
        #expect(table.camera.window.length < loop.length)

        table.pinch(table.notes, at: Self.place, distance: 240, by: 0.25)
        table.run(for: 0.5)

        #expect(table.camera.window.length >= loop.length)
        #expect(table.camera.window.lowerBound <= loop.lowerBound)
        #expect(table.camera.window.upperBound >= loop.upperBound)
    }

    @Test("[SR-d42de5/AK-hs3n] changes the size with a finger that moves down from the line above the notes")
    func enlargesFromLine() {
        let scale: Double = table.camera.scale

        moveUp(by: -110, on: table, from: CGPoint(x: 200, y: 20))

        #expect(table.camera.scale < scale * 0.6)
        #expect(table.session.stage == .song)
        #expect(table.session.position == .zero)
    }
}
