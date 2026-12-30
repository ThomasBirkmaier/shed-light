import CoreGraphics
import PracticeCore
import Testing

@testable import ShedLight

/// Checks what fingers do on the small picture of the song.
@Suite("Line of the song")
struct SongLineTests {
    /// The height of the bars on the line.
    private static let bars: Double = 40
    /// A place on the bars of the line.
    private static let middle: CGPoint = .init(x: 200, y: bars)

    /// The line of the song that comes with the app.
    ///
    /// Its first section has the bars 1 to 4, the verse the bars 5 to 12, and the chorus begins with bar 13. The bars 4
    /// and 12 have a fill.
    private let table: PracticeTable = .init(.upright)

    /// The bars that repeat.
    private var loop: Range<Int> { table.session.loopBars }

    /// Taps a bar, counted from 1, or what stands below it.
    private func tapBar(_ number: Int, atY height: Double = Self.bars) {
        table.tap(table.line, at: CGPoint(x: table.lineX(ofBar: number), y: height))
    }

    @Test(
        "[SR-8cfb8a/AK-h20f] loops a section with a tap on any bar, a fill or its name, and lets go of it",
        arguments: [(5, 40.0), (8, 40), (12, 40), (12, 92), (5, 108)])
    func tapsSection(bar: Int, height: Double) {
        table.send(.togglePlayback)
        tapBar(bar, atY: height)
        table.run(for: 1)
        #expect(table.session.stage == .section)
        #expect(loop == 4..<12)
        #expect(table.session.isPlaying)

        tapBar(6)
        #expect(table.session.stage == .song)
        #expect(table.session.isPlaying)
    }

    @Test("[SR-8cfb8a/AK-m7vd] loops a section instead of another loop, also instead of bars within it")
    func tapsAnotherSection() {
        table.send(.loopBars(5..<7))
        tapBar(6)
        #expect(table.session.stage == .section)
        #expect(loop == 4..<12)

        table.run(for: 1)
        tapBar(2)
        #expect(table.session.stage == .section)
        #expect(loop == 0..<4)
    }

    @Test("[SR-8cfb8a/AK-w8gt] shows at once which section a tap repeats, until the finger rests or moves")
    func showsTouchedSection() {
        let point: CGPoint = .init(x: table.lineX(ofBar: 6), y: Self.bars)
        let verse: Range<Double> = 64..<192
        table.press(table.line, at: point)
        #expect(table.line.touchedPart == verse)
        table.run(for: 0.5)
        #expect(table.line.touchedPart == verse)
        table.run(for: 0.2)
        #expect(table.line.touchedPart == nil)
        table.lift(table.line)
        #expect(table.session.stage == .song)

        table.press(table.line, at: point)
        table.move(table.line, from: point, by: CGSize(width: 0, height: 30), for: 0.1)
        #expect(table.line.touchedPart == nil)
        table.lift(table.line)
        #expect(table.session.stage == .song)

        table.press(table.line, at: point)
        table.move(table.line, from: point, by: CGSize(width: 12, height: 0), for: 0.1)
        #expect(table.line.touchedPart == nil)
        table.lift(table.line)
        #expect(table.session.stage == .song)
    }

    @Test("[SR-8cfb8a/AK-w8gt] forgets the touched section when the song turns out to end before it")
    func losesTouchedSection() throws {
        table.model.learn { session in session.setRecordingDuration(200) }
        let lastBar: PracticeBar = try #require(table.song.practiceBars.last)
        table.send(.addSectionStart(lastBar.range.lowerBound, name: "End"), .goTo(lastBar.range.lowerBound))
        table.showLine(on: .upright)
        let barCount: Int = table.song.practiceBars.count
        table.press(table.line, at: CGPoint(x: table.lineX(ofBar: barCount), y: Self.bars))
        #expect(table.line.touchedPart == lastBar.range.sixteenths)

        table.model.setTouched(.songLine, true)
        table.model.learn { session in session.setRecordingDuration(nil) }
        table.run(for: 0.1)
        #expect(table.line.touchedPart == nil)
    }

    @Test("[SR-c9317b/AK-c2dn] separates the sections by gaps, but not at the ends of the song")
    func separatesSections() {
        let gaps: [Range<Double>] = SongLineGaps.places(between: table.model.picture.sections, scale: 0.7)

        #expect(gaps.count == table.song.sections.count - 1)
        #expect(gaps.first.map { gap in abs(gap.lowerBound - 43.8) < 0.01 } == true)
        #expect(gaps.first.map { gap in abs(gap.upperBound - 45.8) < 0.01 } == true)
    }

    @Test("[SR-c9317b/AK-gkw8] lets exactly the part stand out that the notes show, or the loop")
    func showsPartOfNotes() {
        let small: PracticeTable = .init(.small)
        small.send(.goTo(small.song.practiceBars[9].range.lowerBound))
        #expect(small.model.lineScene.notes == small.camera.window)
        #expect(small.lineCamera.motion.loop == nil)

        small.send(.loopBars(4..<6))
        #expect(small.lineCamera.motion.loop == 64..<96)
    }

    @Test("[SR-8cfb8a/AK-q4xs] marks no bars with a finger that rests, and moves no end of a loop")
    func marksNothing() {
        table.press(table.line, at: CGPoint(x: table.lineX(ofBar: 12), y: Self.bars))
        table.run(for: 1)
        #expect(table.model.shown.stage == .song)
        table.lift(table.line)
        #expect(table.session.stage == .song)

        table.send(.selectSection(1))
        let session: PracticeSession = table.session
        let end: Double = table.lineCamera.x(of: session.loop.sixteenths.upperBound)
        table.drag(
            table.line,
            from: CGPoint(x: end, y: Self.bars),
            by: CGSize(width: 60, height: 0),
            for: 0.4,
            resting: 0.1
        )
        #expect(table.session == session)
    }

    @Test("[SR-8cfb8a/AK-q4xs] does nothing with a finger beside the song or with a second one")
    func ignoresOthers() {
        table.tap(table.line, at: CGPoint(x: 2, y: Self.bars))
        #expect(table.session.stage == .song)

        table.pinch(table.line, at: CGPoint(x: 200, y: Self.bars), distance: 80, by: 2)
        #expect(table.session.stage == .song)
        #expect(table.session.position == .zero)
    }

    @Test("[SR-77b337/AK-k73q] moves the song together with its picture")
    func movesSong() {
        let small: PracticeTable = .init(.small)
        small.send(.goTo(small.song.practiceBars[20].range.lowerBound))
        let start: Double = small.session.position.sixteenths
        let way: Double = 32 * small.lineCamera.layout.scale

        small.drag(small.line, from: Self.middle, by: CGSize(width: -way, height: 0), for: 0.3, resting: 0.1)

        // The first steps show that the finger does not tap.
        #expect(abs(small.session.position.sixteenths - start - 32) < 16)
        #expect(small.session.position.sixteenths > start + 16)
    }

    @Test("[SR-77b337/AK-k73q] moves the stick if the whole song stands on the line")
    func movesStick() {
        let start: CGPoint = .init(x: table.lineX(ofBar: 1), y: Self.bars)
        table.drag(table.line, from: start, by: CGSize(width: 200, height: 0), for: 0.3, resting: 0.1)

        // The first steps show that the finger does not tap.
        #expect((190.0...220).contains(table.sticks.line))
        #expect(table.session.stage == .song)
    }

    @Test("[SR-77b337/AK-r2mb] rolls on after a finger that leaves it, until a tap stops it")
    func rollsOn() {
        let small: PracticeTable = .init(.small)
        small.drag(small.line, from: Self.middle, by: CGSize(width: -90, height: 0), for: 0.1, resting: 0)
        let left: Double = small.model.place.sixteenths
        small.run(for: 0.1)
        #expect(small.model.place.sixteenths > left + 10)

        small.tap(small.line, at: Self.middle)
        let stopped: Double = small.model.place.sixteenths
        small.run(for: 1)

        #expect(small.model.place.sixteenths == stopped)
        #expect(small.session.stage == .song)
    }

    @Test(
        "[SR-77b337/AK-km1z] only looks at another part of the song while a loop repeats",
        arguments: [true, false])
    func looksAround(hasMotion: Bool) {
        let small: PracticeTable = .init(.small)
        small.hasMotion = hasMotion
        small.send(.loopBars(4..<6))
        let session: PracticeSession = small.session
        let start: Double = small.lineCamera.motion.start

        small.drag(small.line, from: Self.middle, by: CGSize(width: -100, height: 0), for: 0.3, resting: 0.1)
        small.run(for: 4)
        #expect(small.lineCamera.motion.start > start + 100)
        #expect(small.session == session)

        small.run(for: 2)
        #expect(abs(small.lineCamera.motion.start - start) < 0.1)
    }

    @Test("[SR-77b337/AK-km1z] lets a loop play on while the drummer looks at another part of the song")
    func playsOn() {
        let small: PracticeTable = .init(.small)
        small.send(.loopBars(0..<4), .togglePlayback)
        let start: Double = small.model.place.sixteenths
        let time: Double = small.rehearsal.clock.time

        small.drag(small.line, from: Self.middle, by: CGSize(width: -100, height: 0), for: 0.3, resting: 0.1)
        small.run(for: 1)

        let passed: Double = (small.rehearsal.clock.time - time) * Double(small.session.beatsPerMinute) / 15
        #expect(passed > 10)
        #expect(abs(small.model.place.sixteenths - start - passed) < 0.1)
        #expect(small.playerPhase == .playing)
        #expect(small.session.loopBars == 0..<4)
    }

    @Test(
        "[SR-77b337/AK-d3vh] shows another loop at once after a look, also while the picture still rolls",
        arguments: [0.1, 0])
    func followsNewLoop(rest: Double) {
        let small: PracticeTable = .init(.small)
        small.send(.loopBars(4..<6))
        small.drag(small.line, from: Self.middle, by: CGSize(width: -200, height: 0), for: 0.3, resting: rest)

        small.send(.loopBars(0..<2))
        small.run(for: 1)

        #expect(small.lineCamera.visible.contains(small.session.loop.sixteenths.lowerBound))
        #expect(small.lineCamera.visible.contains(small.session.loop.sixteenths.upperBound))
    }

    @Test("[SR-619df8/AK-bfbh] plays on at its place if a loop goes while the picture still rolls")
    func endsRollWithLoop() {
        let small: PracticeTable = .init(.small)
        small.send(.togglePlayback, .loopBars(4..<6))
        small.drag(small.line, from: Self.middle, by: CGSize(width: -100, height: 0), for: 0.1, resting: 0)
        let place: Double = small.model.place.sixteenths

        small.model.send(.releaseLoop)
        small.run(for: 0.1)

        #expect(!small.model.lineScene.isScrubbed)
        #expect((place...place + 2).contains(small.model.place.sixteenths))
    }

    @Test("[SR-e4208d/AK-wqw3] marks the bars that repeat, and tells where they are after their release")
    func marksLoop() {
        table.send(.loopBars(5..<7))
        table.run(for: 1)
        let marked: Range<Double> = 80..<112
        #expect(table.lineCamera.motion.loop == marked)
        #expect(table.lineCamera.motion.loopOpacity == 1)
        #expect(table.model.lineScene.loop == marked)
        #expect(table.model.lineScene.restingLoops.isEmpty)

        table.send(.releaseLoop)
        table.run(for: 1)
        #expect(table.lineCamera.motion.loop == nil)
        // The other bars step back only while the scene has a loop.
        #expect(table.model.lineScene.loop == nil)
        #expect(table.model.lineScene.restingLoops.map(\.range) == [marked])
    }

    @Test("[SR-c9317b/AK-ksh6] flows below the stick, which stands at the same place as in the notes")
    func flowsWithNotes() {
        let small: PracticeTable = .init(.small)
        let stick: Double = small.sticks.notes
        small.send(.togglePlayback)

        for _: Int in 0..<40 {
            small.run(for: 0.2)
            #expect(abs(small.sticks.notes - stick) < 0.01)
            #expect(abs(small.sticks.line - stick) < 0.01)
        }
        #expect(small.model.place.sixteenths > 16)
    }

    @Test("[SR-c9317b/AK-ksh6] glides to a place that the drummer chooses and flows on from there")
    func glides() {
        let small: PracticeTable = .init(.small)
        small.send(.togglePlayback)
        let start: Double = small.lineCamera.motion.start
        small.model.send(.goTo(small.song.practiceBars[20].range.lowerBound))
        small.run(for: 0.05)
        let way: Double = small.lineCamera.motion.start
        small.run(for: 1)

        #expect(way > start + 10)
        #expect(way < small.lineCamera.motion.start - 10)
        #expect(abs(small.sticks.line - small.sticks.notes) < 0.01)
    }

    @Test("[SR-c9317b/AK-ksh6] is at a chosen place at once if the drummer wants less motion")
    func jumps() {
        let small: PracticeTable = .init(.small)
        small.hasMotion = false
        small.send(.togglePlayback)
        let start: Double = small.lineCamera.motion.start

        small.model.send(.goTo(small.song.practiceBars[20].range.lowerBound))
        small.run(for: 0.01)

        #expect(small.lineCamera.motion.start > start + 10)
        #expect(abs(small.sticks.line - small.sticks.notes) < 0.01)
    }
}
