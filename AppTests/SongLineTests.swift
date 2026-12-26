import Foundation
import PracticeCore
import Testing

@testable import ShedLoop

/// Checks what fingers do on the small picture of the song.
@Suite("Line of the song")
struct SongLineTests {
    /// The height of the bars, the numbers of the fills and the names of the sections on the line.
    private static let bars: Double = 40
    private static let numbers: Double = 92
    private static let names: Double = 108

    /// The line of the song that comes with the app.
    ///
    /// Its fills stand in the bars 4, 12, 16, 20, 32, 36 and 40; those in the bars 16 and 36 only in the second half.
    /// The chorus begins with bar 13 and the storm with bar 25.
    private let table: PracticeTable = .init(.upright)

    /// The bars that repeat.
    private var loop: Range<Int> { table.session.loopBars }

    /// Taps a bar, counted from 1.
    private func tapBar(_ number: Int) {
        table.tap(table.line, at: CGPoint(x: table.lineX(ofBar: number), y: Self.bars))
        table.run(for: 1)
    }

    /// Puts a finger on a bar, counted from 1, and lets it rest for a while.
    private func rest(onBar number: Int, for time: TimeInterval) -> CGPoint {
        let point: CGPoint = .init(x: table.lineX(ofBar: number), y: Self.bars)
        table.press(table.line, at: point)
        table.run(for: time)
        return point
    }

    /// Returns the number of a fill, counted from 1.
    private func fill(_ number: Int) throws -> SpotID {
        try #require(table.song.spots.first { spot in spot.number == number }).id
    }

    @Test("[SR-8cfb8a/AK-r5rc] loops a fill with a tap on it or a little before it")
    func tapsFill() {
        tapBar(12)
        #expect(table.session.stage == .fill)
        #expect(loop == 10..<13)
        table.send(.setStage(.song), .goTo(.zero))

        let start: Double = table.lineCamera.x(of: 11)
        table.tap(table.line, at: CGPoint(x: start - 6, y: Self.bars))
        #expect(table.session.stage == .fill)
        table.send(.setStage(.song), .goTo(.zero))

        table.tap(table.line, at: CGPoint(x: table.lineCamera.x(of: 12) + 2, y: Self.bars))
        #expect(table.session.stage == .song)
        #expect(table.session.position == table.song.practiceBars[12].range.lowerBound)
    }

    @Test("[SR-8cfb8a/AK-g48t] lets go of a loop with a tap on it")
    func tapsLoop() throws {
        table.send(.selectSpot(try fill(2)))
        tapBar(12)
        #expect(table.session.stage == .song)

        table.send(.loopBars(4..<8))
        tapBar(6)
        #expect(table.session.stage == .song)
    }

    @Test("[SR-8cfb8a/AK-p798] loops a fill in the loop of its section")
    func tapsFillInSection() {
        table.send(.selectSection(1))
        tapBar(12)

        #expect(table.session.stage == .fill)
        #expect(loop == 10..<13)
    }

    @Test("[SR-8cfb8a/AK-y9nd] goes on at a bar beside the loop")
    func tapsBesideLoop() {
        table.send(.loopBars(4..<8), .togglePlayback)
        table.tap(table.line, at: CGPoint(x: table.lineX(ofBar: 10), y: Self.bars))

        #expect(table.session.stage == .song)
        #expect(table.session.isPlaying)
        #expect(table.session.position == table.song.practiceBars[9].range.lowerBound)
    }

    @Test("[SR-8cfb8a/AK-p4fy] loops a fill with a tap on its number, and lets go of it with another one")
    func tapsNumber() {
        table.tap(table.line, at: CGPoint(x: table.lineX(ofBar: 12), y: Self.numbers))
        table.run(for: 1)
        #expect(table.session.stage == .fill)
        #expect(table.session.spot?.number == 2)

        table.tap(table.line, at: CGPoint(x: table.lineX(ofBar: 12), y: Self.numbers))
        #expect(table.session.stage == .song)
    }

    @Test("[SR-8cfb8a/AK-h20f] loops a section with a tap on its name, and lets go of it with another one")
    func tapsName() {
        table.tap(table.line, at: CGPoint(x: table.lineX(ofBar: 5), y: Self.names))
        table.run(for: 1)
        #expect(table.session.stage == .section)
        #expect(loop == 4..<12)

        table.tap(table.line, at: CGPoint(x: table.lineX(ofBar: 5), y: Self.names))
        #expect(table.session.stage == .song)
    }

    @Test("[SR-ec714d/AK-z8zw] loops the fill under a finger that rests")
    func holdsFill() {
        _ = rest(onBar: 12, for: 0.4)
        #expect(table.model.shown.stage == .song)
        table.run(for: 0.05)
        #expect(table.model.shown.stage == .fill)
        #expect(table.model.shown.loopBars == 10..<13)
        #expect(table.session.stage == .song)

        table.lift(table.line)

        #expect(table.session.stage == .fill)
        #expect(loop == 10..<13)
    }

    @Test("[SR-ec714d/AK-pzjh] loops four bars counted from the start of the section where no fill is")
    func holdsBars() {
        _ = rest(onBar: 10, for: 0.5)
        table.lift(table.line)

        #expect(table.session.stage == .bars)
        #expect(loop == 8..<12)
    }

    @Test("[SR-ec714d/AK-xfps] grows a line out of the finger")
    func growsLine() throws {
        let finger: CGPoint = rest(onBar: 10, for: 0.1)
        #expect(table.line.growingLine == nil)

        table.run(for: 0.05)
        let short: Range<Double> = try #require(table.line.growingLine)
        table.run(for: 0.25)
        let long: Range<Double> = try #require(table.line.growingLine)

        #expect(short.contains(finger.x))
        #expect(short.length < long.length * 0.5)
        #expect(abs(long.lowerBound - table.lineCamera.x(of: 8)) < 2)
        #expect(abs(long.upperBound - table.lineCamera.x(of: 12)) < 2)
    }

    @Test("[SR-ec714d/AK-wgp4] makes the loop longer when the finger moves on")
    func widens() {
        let finger: CGPoint = rest(onBar: 10, for: 0.5)
        let way: Double = table.lineX(ofBar: 12) - finger.x
        table.move(table.line, from: finger, by: CGSize(width: way, height: 0), for: 0.2)
        #expect(table.model.shown.loopBars == 8..<14)

        table.lift(table.line)

        #expect(loop == 8..<14)
    }

    @Test("[SR-ec714d/AK-rhzf] marks nothing with a finger that leaves or moves too early")
    func leavesEarly() {
        let finger: CGPoint = rest(onBar: 10, for: 0.3)
        table.lift(table.line)
        #expect(table.session.stage == .song)

        _ = rest(onBar: 10, for: 0.3)
        table.move(table.line, from: finger, by: CGSize(width: -30, height: 0), for: 0.3)
        table.run(for: 0.5)
        #expect(table.model.shown.stage == .song)
        table.lift(table.line)
        #expect(table.session.stage == .song)
    }

    @Test("[SR-341591/AK-f685] changes the bars before every fill with the start of the loop")
    func pullsStart() throws {
        table.send(.selectSpot(try fill(2)))
        func pullStart(to place: Double) {
            let start: CGPoint = .init(x: table.lineCamera.x(of: Double(loop.lowerBound)), y: Self.bars)
            let way: Double = table.lineCamera.x(of: place) - start.x
            table.drag(table.line, from: start, by: CGSize(width: way, height: 0), for: 0.3, resting: 0.1)
            table.run(for: 1)
        }

        pullStart(to: 9)
        #expect(table.session.settings.leadBars == 2)
        #expect(loop == 9..<13)

        pullStart(to: 11)
        #expect(table.session.settings.leadBars == 0)
        #expect(loop == 11..<13)
    }

    @Test("[SR-341591/AK-y4sn] makes an own loop when an end goes farther away than a fill allows")
    func pullsFarAway() throws {
        table.send(.selectSpot(try fill(7)))
        table.run(for: 1)
        let spot: Spot = try #require(table.session.spot)
        let touch: SongLineTouch = .init(session: table.session)
        let bar: Int = spot.barIndex

        #expect(touch.action(forPulled: bar - 9..<bar + 1) == .loopBars(bar - 9..<bar + 1))
        table.send(touch.action(forPulled: bar - 8..<bar + 1))
        #expect(table.session.stage == .fill)
        #expect(table.session.settings.leadBars == 8)
    }

    @Test("[SR-341591/AK-m6zc] changes nothing with a finger that moves from the middle of a long loop")
    func ignoresMiddle() {
        table.send(.selectSection(1))
        table.run(for: 1)
        let session: PracticeSession = table.session
        let start: CGPoint = .init(x: table.lineCamera.x(of: 7.5), y: Self.bars)
        #expect(start.x - table.lineCamera.x(of: 4) > 22)

        table.drag(table.line, from: start, by: CGSize(width: 90, height: 0), for: 0.4, resting: 0.1)

        #expect(table.session == session)
    }

    @Test("[SR-341591/AK-e9px] takes the end of a short loop to which the finger goes", arguments: [-1.0, 1])
    func takesEndByDirection(direction: Double) {
        table.pinch(table.line, at: CGPoint(x: 200, y: Self.bars), distance: 200, by: 0.2)
        table.send(.loopBars(20..<22))
        table.run(for: 1)
        table.pinch(table.line, at: CGPoint(x: 200, y: Self.bars), distance: 200, by: 0.2)
        let start: CGPoint = .init(x: table.lineCamera.x(of: 21), y: Self.bars)
        #expect(table.lineCamera.motion.barWidth < 11)

        table.drag(
            table.line,
            from: start,
            by: CGSize(width: direction * 60, height: 0),
            for: 0.4,
            resting: 0.1
        )

        #expect((loop.lowerBound < 20) == (direction < 0))
        #expect((loop.upperBound > 22) == (direction > 0))
    }

    @Test("[SR-77b337/AK-k73q] moves the song together with its picture")
    func movesSong() {
        table.send(.goTo(table.song.practiceBars[20].range.lowerBound))
        let width: Double = table.lineCamera.motion.barWidth
        let start: CGPoint = .init(x: 200, y: Self.bars)

        table.drag(table.line, from: start, by: CGSize(width: -2 * width, height: 0), for: 0.3, resting: 0.1)

        #expect(abs(table.song.barPlace(of: table.session.position) - 22) < 0.05)
    }

    @Test("[SR-77b337/AK-km1z] only looks at another part of the song while a loop repeats")
    func looksAround() {
        table.send(.loopBars(4..<6))
        let session: PracticeSession = table.session
        let center: Double = table.lineCamera.motion.center

        let start: CGPoint = .init(x: 400, y: Self.bars)
        table.drag(table.line, from: start, by: CGSize(width: -200, height: 0), for: 0.3, resting: 0.1)
        table.run(for: 4)
        #expect(table.lineCamera.motion.center > center + 5)
        #expect(table.session == session)

        table.run(for: 2)
        #expect(abs(table.lineCamera.motion.center - center) < 0.1)
    }

    @Test("[SR-77b337/AK-d3vh] shows another loop at once after a look at another part of the song")
    func followsNewLoop() {
        table.send(.loopBars(4..<6))
        let start: CGPoint = .init(x: 400, y: Self.bars)
        table.drag(table.line, from: start, by: CGSize(width: -200, height: 0), for: 0.3, resting: 0.1)

        table.send(.loopBars(0..<2))
        table.run(for: 1)

        #expect(table.lineCamera.visible.contains(0.5))
        #expect(table.lineCamera.visible.contains(1.5))
    }

    @Test("[SR-77b337/AK-xx7r] makes the bars wider with two fingers, up to a limit")
    func pinches() {
        table.send(.goTo(table.song.practiceBars[20].range.lowerBound))
        let width: Double = table.lineCamera.motion.barWidth
        let place: Double = table.lineCamera.place(atX: 200)

        table.pinch(table.line, at: CGPoint(x: 200, y: Self.bars), distance: 80, by: 2)
        #expect(abs(table.lineCamera.motion.barWidth - min(46, width * 2)) < 0.01)
        // One finger arrives before the other one, so the middle between them moves a little on the way.
        #expect(abs(table.lineCamera.place(atX: 200) - place) < 1)

        table.pinch(table.line, at: CGPoint(x: 200, y: Self.bars), distance: 80, by: 4)
        #expect(table.lineCamera.motion.barWidth == 46)
    }
}
