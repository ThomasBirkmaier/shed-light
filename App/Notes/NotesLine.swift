import CoreFoundation
import Notation
import PracticeCore

/// The line above the notes, on which a finger marks bars.
struct NotesLine {
    /// How far beside an end of a loop a finger still takes it, in points.
    private static let endReach: Double = 44

    /// The times of the bars in sixteenth notes from the start of the song.
    let bars: [Range<Double>]

    /// Returns what a finger on the line does that moves to the side.
    ///
    /// It moves an end of the bars that repeat, or of those that a touch can bring back. Elsewhere it marks new bars,
    /// but not while the marked bars repeat: a finger that misses their end would replace them by others.
    ///
    /// - Parameters:
    ///   - marking: The finger.
    ///   - scene: What plays.
    ///   - camera: The view of the song.
    /// - Returns: What the finger pulls, or nothing if it is not near an end of the marked bars that repeat.
    func pull(
        by marking: StageFinger.Marking,
        in scene: NotesCamera.Scene,
        through camera: NotesCamera
    ) -> MarkPull? {
        let x: Double = marking.start.x
        let track: LoopTrack = .init(
            lines: bars.map(\.lowerBound) + [camera.view.end],
            // The view may already reach beyond the song, and it must not jump when the finger starts.
            limits: min(0, camera.window.lowerBound)..<max(camera.view.end, camera.window.upperBound),
            width: camera.view.room
        )
        return start(at: x, movingBy: marking.point.x - x, in: scene, through: camera).map { start in
            MarkPull(
                pull: LoopPull(start.loop, along: track, in: camera.window, fingerAt: x - camera.view.margin),
                movesMarking: start.movesMarking
            )
        }
    }

    /// Returns the place in the song that a finger touches.
    ///
    /// - Parameters:
    ///   - x: The distance of the finger from the left edge of the stage in points.
    ///   - camera: The view of the song.
    /// - Returns: The place.
    func place(atX x: Double, through camera: NotesCamera) -> Position {
        Position(sixteenths: max(0, camera.position(atX: x)))
    }

    /// Returns which bars a finger changes that moves to the side, or nothing if it changes none.
    private func start(
        at x: Double,
        movingBy way: Double,
        in scene: NotesCamera.Scene,
        through camera: NotesCamera
    ) -> (loop: LoopPull.Start, movesMarking: Bool)? {
        let isMarkingOn: Bool = scene.loop != nil && !scene.isSection
        if let loop: Range<Double> = scene.loop {
            if let side: LoopGrip.Side = grip(of: loop, through: camera).side(at: x, movingBy: way) {
                return (LoopPull.Start(bars: indices(of: loop), side: side), isMarkingOn)
            }
        }
        guard !isMarkingOn else {
            return nil
        }
        for loop: RestingLoop in scene.restingLoops {
            if let side: LoopGrip.Side = grip(of: loop.range, through: camera).side(at: x) {
                return (LoopPull.Start(bars: indices(of: loop.range), side: side), loop.isMarking)
            }
        }
        let bar: Int = bar(at: camera.position(atX: x))
        return (LoopPull.Start(bars: bar..<bar + 1, side: nil), false)
    }

    /// Returns the ends of some bars.
    private func grip(of loop: Range<Double>, through camera: NotesCamera) -> LoopGrip {
        LoopGrip(ends: camera.x(of: loop), outerReach: Self.endReach)
    }

    /// Returns the indices of the bars in a part of the song.
    private func indices(of part: Range<Double>) -> Range<Int> {
        let first: Int = bar(at: part.lowerBound)
        let last: Int = bars.lastIndex { bar in bar.lowerBound < part.upperBound } ?? first
        return first..<max(first, last) + 1
    }

    /// Returns the index of the bar that plays at a time, or of the nearest one.
    private func bar(at time: Double) -> Int {
        max(0, (bars.lastIndex { bar in bar.lowerBound <= time }) ?? 0)
    }
}
