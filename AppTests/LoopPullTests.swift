import Foundation
import Testing

@testable import ShedLight

/// Checks how a loop follows a finger that pulls one of its ends.
@Suite("Pulling a loop")
struct LoopPullTests {
    /// The width of the view, which is as wide as the screen.
    private static let width: Double = 400
    /// The time between two frames in seconds.
    private static let frame: TimeInterval = 0.01

    /// Returns a loop in a song of 40 bars, of which ten are in view from the bar with the index 10 on; each bar takes
    /// 40 points.
    private func pull(_ start: LoopPull.Start, fingerAt x: Double) -> LoopPull {
        LoopPull(
            start,
            along: LoopTrack(lines: (0...40).map { line in Double(line) }, limits: 0..<40, width: Self.width),
            in: 10..<20,
            fingerAt: x
        )
    }

    /// Moves the finger and lets it rest there for a while.
    private func move(_ pull: inout LoopPull, to x: Double, resting time: TimeInterval = 0) {
        pull.move(to: x, on: 0...Self.width, after: 0)
        for _: Int in 0..<Int((time / Self.frame).rounded()) {
            pull.move(to: x, on: 0...Self.width, after: Self.frame)
        }
    }

    /// Returns the distance of a bar line from the left edge.
    private func x(of line: Double, in pull: LoopPull) -> Double {
        (line - pull.view.lowerBound) / pull.view.length * Self.width
    }

    @Test("[SR-341591/AK-w2kd] moves the end by a bar when the finger has gone half of it")
    func movesByBars() {
        var pull: LoopPull = pull(LoopPull.Start(bars: 12..<14, side: .end), fingerAt: 160)
        move(&pull, to: 179)
        #expect(pull.marked == 12..<14)
        move(&pull, to: 181)
        #expect(pull.marked == 12..<15)
        move(&pull, to: 221)
        #expect(pull.marked == 12..<16)
        move(&pull, to: 162)
        #expect(pull.marked == 12..<14)
        #expect(pull.view == 10..<20)
    }

    @Test("[SR-341591/AK-w2kd] keeps at least one bar")
    func keepsBar() {
        var pull: LoopPull = pull(LoopPull.Start(bars: 12..<14, side: .end), fingerAt: 160)
        move(&pull, to: 20)
        #expect(pull.marked == 12..<13)

        pull = self.pull(LoopPull.Start(bars: 12..<14, side: .start), fingerAt: 80)
        move(&pull, to: 380)
        #expect(pull.marked == 13..<14)
    }

    @Test("[SR-341591/AK-n7rb] needs less way for the first bar if the finger came down beyond the end")
    func forgivesMiss() {
        var pull: LoopPull = pull(LoopPull.Start(bars: 14..<16, side: .start), fingerAt: 145)
        move(&pull, to: 136)
        #expect(pull.marked == 13..<16)
    }

    @Test(
        "[SR-341591/AK-hzvh] keeps the other end in its place while the view shrinks",
        arguments: [false, true])
    func keepsOtherEnd(isStart: Bool) {
        let bars: Range<Int> = isStart ? 11..<15 : 15..<19
        let fixed: Double = 15
        let start: LoopPull.Start = .init(bars: bars, side: isStart ? .start : .end)
        var pull: LoopPull = pull(start, fingerAt: isStart ? 40 : 360)
        let place: Double = x(of: fixed, in: pull)

        move(&pull, to: isStart ? 39 : 361)
        move(&pull, to: isStart ? 27 : 373, resting: 0.4)
        #expect(pull.marked == bars)
        #expect(pull.view == 10..<20)
        move(&pull, to: isStart ? 25 : 375, resting: 0.4)
        #expect(pull.marked == (isStart ? 10..<15 : 15..<20))
        move(&pull, to: isStart ? 15 : 385, resting: 0.4)
        #expect(pull.marked == (isStart ? 10..<15 : 15..<20))
        move(&pull, to: isStart ? 11 : 389, resting: 0.4)

        #expect(pull.marked == (isStart ? 9..<15 : 15..<21))
        #expect(pull.view.length > 10)
        #expect(abs(x(of: fixed, in: pull) - place) < 0.5)
        let end: Double = x(of: isStart ? 9 : 21, in: pull)
        #expect(end >= 8)
        #expect(end <= 392)
    }

    @Test(
        "[SR-341591/AK-c3xm] grows on its own while the finger is at the edge of the screen, up to the song")
    func growsAtEdge() {
        var pull: LoopPull = pull(LoopPull.Start(bars: 12..<18, side: .end), fingerAt: 320)
        move(&pull, to: 390)
        let first: Int = pull.marked.upperBound
        move(&pull, to: 390, resting: 0.4)
        #expect(pull.marked.upperBound == first)
        move(&pull, to: 390, resting: 0.1)
        #expect(pull.marked.upperBound == first + 1)
        move(&pull, to: 390, resting: 0.32)
        #expect(pull.marked.upperBound == first + 2)

        move(&pull, to: 390, resting: 20)
        #expect(pull.marked == 12..<40)
        #expect(abs(pull.view.upperBound - 40) < 1)
        #expect(pull.view.lowerBound >= 0)
        #expect(pull.view.contains(12))
    }

    @Test("[SR-341591/AK-c3xm] counts the time at the edge of the screen anew after the finger has left it")
    func restsAnew() {
        var pull: LoopPull = pull(LoopPull.Start(bars: 12..<18, side: .end), fingerAt: 320)
        move(&pull, to: 390, resting: 0.4)
        let bars: Range<Int> = pull.marked

        move(&pull, to: 385, resting: 0.1)
        move(&pull, to: 390, resting: 0.4)
        #expect(pull.marked == bars)

        move(&pull, to: 390, resting: 0.1)
        #expect(pull.marked != bars)
    }

    @Test("[SR-341591/AK-c3xm] makes room for the whole song, wherever the view of the notes begins")
    func showsWholeSong() {
        for step: Int in 1...100 {
            // The notes begin a little before the first bar, at a place that no number of bits holds exactly.
            let start: Double = Double(step) * -0.0731
            let track: LoopTrack = .init(
                lines: (0...40).map { line in Double(line) },
                limits: start..<40,
                width: Self.width
            )
            let view: LoopTrack.View? = track.view(
                from: LoopTrack.View(start..<start + 10, ofWidth: Self.width),
                showing: 40,
                around: 0,
                inside: 8,
                room: 12
            )
            #expect(abs((view?.start ?? 0) - start) < 0.001)
            #expect(abs((view?.x(of: 40) ?? 0) - Self.width) < 8.001)
        }
    }

    @Test("[SR-2fc49c/AK-hvdy] marks the bars from the first one to the one under the finger")
    func marksNewBars() {
        var pull: LoopPull = pull(LoopPull.Start(bars: 13..<14, side: nil), fingerAt: 140)
        #expect(pull.marked == 13..<14)
        move(&pull, to: 165)
        #expect(pull.marked == 13..<15)
        move(&pull, to: 205)
        #expect(pull.marked == 13..<16)
        move(&pull, to: 130)
        #expect(pull.marked == 13..<14)
        move(&pull, to: 75)
        #expect(pull.marked == 11..<14)
    }
}
