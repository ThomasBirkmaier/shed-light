import Foundation

/// A finger that pulls an end of a loop from bar to bar, or marks new bars.
///
/// The other end stays where it is on the screen. If the next bar has no room, the view shrinks around that end just
/// enough to show it, and the way of the finger counts afresh from there. At the edge of the screen, where the finger
/// has no way left, the loop grows on its own.
///
/// A place counts in sixteenth notes. All distances are points from the left edge of the view.
struct LoopPull {
    /// The bars of the loop at the start, and what the finger does with them.
    struct Start {
        /// The bars.
        let bars: Range<Int>
        /// The end that the finger pulls, or nothing if it marks new bars: more of them belong to the loop as soon as
        /// the finger leaves these.
        let side: LoopGrip.Side?
    }

    private enum Metrics {
        /// How far the finger goes until the end moves on: at least and at most, and as a share of the way that is left
        /// to the edge of the screen.
        static let steps: ClosedRange<Double> = 12...22
        static let roomShare: Double = 0.35
        /// The shortest first step of a finger that came down beyond the end.
        static let leastStep: Double = 8
        /// How early the end goes back to the bar line before it, at most and as a share of the bar.
        static let backReach: Double = 8
        static let backShare: Double = 0.2
        /// The space between the end and the edge of the view.
        static let margins: ClosedRange<Double> = 8...24
        static let newMargin: Double = 20
        /// The room that a loop has at least while the view shrinks.
        static let leastRoom: Double = 20
        /// How close to the edge of the screen the loop grows on its own.
        static let edge: Double = 14
        /// The time in seconds until it does, and between two steps.
        static let edgeRest: TimeInterval = 0.45
        static let edgeStep: TimeInterval = 0.32
        /// How many bars a long loop grows with one step, as a share of its bars.
        static let edgeShare: Double = 0.06
        /// The time in seconds in which the largest part of a change of the view is done.
        static let glideTime: Double = 0.06
        /// The distance below which the view has arrived.
        static let tolerance: Double = 0.3
    }

    /// The track along which the end moves.
    private let track: LoopTrack
    /// The bars at the start.
    private let bars: Range<Int>
    /// Tells whether the finger marks new bars, so that the bar under it belongs to them.
    private let isNew: Bool
    /// The space between the end and the edge of the view.
    private let margin: Double
    /// How far beyond the end the finger came down.
    private let miss: Double

    /// The end that moves, or nothing as long as the finger is on the bars from which it started.
    private var side: LoopGrip.Side?
    /// The bar line at which this end lies, given by its index.
    private var line: Int
    /// The distance of the end that belongs to a distance of the finger.
    private var end: Double
    private var finger: Double
    /// Tells whether the view shrank for the last step.
    private var isFresh: Bool = false
    /// The way from the finger to the edge of the screen when its way started to count, or nothing before the first
    /// step.
    private var room: Double?
    /// How long the finger has been at the edge of the screen, in seconds.
    private var edgeTime: TimeInterval = 0
    /// The view that the last step needs.
    private var target: LoopTrack.View

    /// The part of the song that is in view.
    private(set) var view: Range<Double>

    /// The bars that repeat now.
    var marked: Range<Int> {
        switch side {
        case .end:
            bars.lowerBound..<line

        case .start:
            line..<bars.upperBound

        case nil:
            bars
        }
    }

    /// Tells whether the finger pulled an end of the loop and brought it back to where it was.
    var isUnchanged: Bool { !isNew && marked == bars }

    /// Follows a finger from now on.
    ///
    /// - Parameters:
    ///   - start: What the finger does.
    ///   - track: The track along which the end moves.
    ///   - view: The part of the song that is in view.
    ///   - x: The place at which the finger came down.
    init(_ start: Start, along track: LoopTrack, in view: Range<Double>, fingerAt x: Double) {
        self.track = track
        self.view = view
        bars = start.bars
        finger = x
        target = LoopTrack.View(view, ofWidth: track.width)
        side = start.side
        isNew = start.side == nil
        line = start.side == .end ? start.bars.upperBound : start.bars.lowerBound
        guard let pulled: LoopGrip.Side = start.side else {
            margin = Metrics.newMargin
            miss = 0
            end = x
            return
        }
        end = target.x(of: track.lines[line])
        margin = pulled.room(at: end, on: 0...track.width).clamped(to: Metrics.margins)
        miss = max(0, (x - end) * pulled.direction)
    }

    /// Follows the finger, or lets it rest for a while.
    ///
    /// - Parameters:
    ///   - x: The place of the finger.
    ///   - screen: The left and the right edge of the screen.
    ///   - time: The time since the last step in seconds.
    mutating func move(to x: Double, on screen: ClosedRange<Double>, after time: TimeInterval) {
        if room == nil {
            room = side.map { side in side.room(at: x, on: screen) }
        }
        while step(to: x, on: screen) {
            // The finger can pass several bars at once.
        }
        growAtEdge(fingerAt: x, on: screen, after: time)
        glide(for: time)
    }

    /// Moves the end by one bar if the finger went far enough.
    ///
    /// - Parameters:
    ///   - x: The place of the finger.
    ///   - screen: The left and the right edge of the screen.
    /// - Returns: Whether the end may have to move on.
    private mutating func step(to x: Double, on screen: ClosedRange<Double>) -> Bool {
        // The way comes first, so that a finger that rests leaves the end exactly where it is.
        let wanted: Double = end + (x - finger)
        guard let side: LoopGrip.Side else {
            return takeSide(at: wanted)
        }
        if goOut(on: side, to: wanted, fingerAt: x, on: screen) || goBack(on: side, to: wanted) {
            return true
        }
        if isNew, line == firstLine(of: side), way(on: side, to: wanted, from: line) < 0 {
            self.side = nil
            isFresh = false
        }
        return false
    }

    /// Decides which end of new bars moves as soon as the finger leaves the bars from which it started.
    private mutating func takeSide(at wanted: Double) -> Bool {
        let sides: [LoopGrip.Side] = [.start, .end]
        side = sides.first { side in way(on: side, to: wanted, from: firstLine(of: side)) > 0 }
        line = side.map(firstLine) ?? line
        return side != nil
    }

    /// Makes the loop one bar longer if the finger went far enough.
    ///
    /// - Parameters:
    ///   - side: The end that moves.
    ///   - wanted: The place at which the end would be if it went with the finger.
    ///   - x: The place of the finger.
    ///   - screen: The left and the right edge of the screen.
    /// - Returns: Whether the loop got longer.
    private mutating func goOut(
        on side: LoopGrip.Side,
        to wanted: Double,
        fingerAt x: Double,
        on screen: ClosedRange<Double>
    ) -> Bool {
        let next: Int = line + side.step
        guard track.lines.indices.contains(next) else {
            return false
        }
        let width: Double = abs(way(on: side, to: self.x(ofLine: next), from: line))
        let full: Double = ((room ?? 0) * Metrics.roomShare).clamped(to: Metrics.steps)
        let step: Double = isNew ? 0 : min(width.half, isFresh ? full : max(Metrics.leastStep, full - miss))
        let rest: Double = way(on: side, to: wanted, from: line)
        guard rest > step else {
            return false
        }
        let used: Double = isFresh && !isNew ? min(width, full) : step
        if place(at: next, on: side, rest: rest - used, fingerAt: x) {
            room = side.room(at: x, on: screen)
        }
        return true
    }

    /// Makes the loop one bar shorter if the finger came back to the bar line before its end.
    private mutating func goBack(on side: LoopGrip.Side, to wanted: Double) -> Bool {
        let last: Int = line - side.step
        // At least one bar stays, and of new bars those from which the finger started.
        let first: Int = isNew ? firstLine(of: side) : fixedLine(for: side) + side.step
        guard (last - first) * side.step >= 0 else {
            return false
        }
        let width: Double = abs(way(on: side, to: x(ofLine: last), from: line))
        let reach: Double = isNew ? 0 : min(width * Metrics.backShare, Metrics.backReach)
        guard way(on: side, to: wanted, from: last) < reach else {
            return false
        }
        line = last
        return true
    }

    /// Puts the end at a bar line, for which the view shrinks if there is no room.
    ///
    /// - Parameters:
    ///   - next: The index of the bar line.
    ///   - side: The end.
    ///   - rest: How far the finger is beyond the place at which the end moved.
    ///   - x: The place of the finger.
    /// - Returns: Whether the view shrank.
    @discardableResult
    private mutating func place(
        at next: Int,
        on side: LoopGrip.Side,
        rest: Double,
        fingerAt x: Double
    ) -> Bool {
        line = next
        let wider: LoopTrack.View? = track.view(
            from: target,
            showing: next,
            around: fixedLine(for: side),
            inside: margin,
            room: Metrics.leastRoom
        )
        guard let wider: LoopTrack.View else {
            return false
        }
        target = wider
        isFresh = true
        count(from: x, on: side, rest: rest)
        return true
    }

    /// Lets the way of the finger count afresh from its present place.
    private mutating func count(from x: Double, on side: LoopGrip.Side, rest: Double) {
        finger = x
        end = self.x(ofLine: isNew ? line - side.step : line) + rest * side.direction
    }

    /// Lets the loop grow bar by bar while the finger is at the edge of the screen.
    private mutating func growAtEdge(
        fingerAt x: Double,
        on screen: ClosedRange<Double>,
        after time: TimeInterval
    ) {
        guard let side: LoopGrip.Side, side.room(at: x, on: screen) < Metrics.edge else {
            edgeTime = 0
            return
        }
        edgeTime += time
        let isLast: Bool = !track.lines.indices.contains(line + side.step)
        guard edgeTime > Metrics.edgeRest, !isLast else {
            return
        }
        edgeTime -= Metrics.edgeStep
        let count: Int = max(1, Int((Double(marked.count) * Metrics.edgeShare).rounded()))
        let next: Int = min(max(line + count * side.step, 0), track.lines.count - 1)
        place(at: next, on: side, rest: 0, fingerAt: x)
        self.count(from: x, on: side, rest: 0)
    }

    /// Lets the view go on to the one that the last step needs.
    private mutating func glide(for time: TimeInterval) {
        let share: Double = 1 - exp(-time / Metrics.glideTime)
        let length: Double = track.width / target.scale
        let start: Double = view.lowerBound + (target.start - view.lowerBound) * share
        let shown: Double = view.length + (length - view.length) * share
        let isThere: Bool =
            abs(start - target.start) * target.scale < Metrics.tolerance
            && abs(shown - length) * target.scale < Metrics.tolerance
        view = isThere ? target.start..<target.start + length : start..<start + shown
    }

    /// Returns the bar line from which an end starts to move.
    private func firstLine(of side: LoopGrip.Side) -> Int {
        side == .start ? bars.lowerBound : bars.upperBound
    }

    /// Returns the bar line at the other end, which stays.
    private func fixedLine(for side: LoopGrip.Side) -> Int {
        side == .start ? bars.upperBound : bars.lowerBound
    }

    /// Returns how far a place is beyond a bar line, seen from the loop.
    private func way(on side: LoopGrip.Side, to place: Double, from line: Int) -> Double {
        (place - x(ofLine: line)) * side.direction
    }

    /// Returns the distance of a bar line from the left edge after the view has arrived.
    private func x(ofLine index: Int) -> Double {
        target.x(of: track.lines[index])
    }
}
