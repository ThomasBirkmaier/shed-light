import CoreFoundation
import Notation
import PracticeCore

/// The line above the notes, on which a finger marks bars.
struct NotesLine {
    /// How far beside an end of a loop a finger still takes it, in points.
    private static let endReach: Double = 44

    /// The times of the bars in sixteenth notes from the start of the song.
    let bars: [Range<Double>]

    /// Returns what a finger on the line pulls that moves to the side.
    ///
    /// It moves an end of the loop, also of one that repeated before. Only without a loop, it marks new bars elsewhere:
    /// a finger that misses an end would replace the loop by another one.
    ///
    /// - Parameters:
    ///   - marking: The finger.
    ///   - scene: What plays.
    ///   - camera: The view of the song.
    /// - Returns: The end or the new bars, or nothing if the finger is not near an end of the loop.
    func pull(
        by marking: StageFinger.Marking,
        in scene: NotesCamera.Scene,
        through camera: NotesCamera
    ) -> LoopPull? {
        let track: LoopTrack = .init(
            lines: bars.map(\.lowerBound) + [camera.view.end],
            // The view may already reach beyond the song, and it must not jump when the finger starts.
            limits: min(0, camera.window.lowerBound)..<max(camera.view.end, camera.window.upperBound),
            width: camera.view.room
        )
        return start(of: marking, in: scene, through: camera).map { start in
            LoopPull(start, along: track, in: camera.window, fingerAt: marking.start.x - camera.view.margin)
        }
    }

    /// Returns what a tap on the line does: it switches the loop off or on again, or goes to a bar if there is none.
    ///
    /// - Parameters:
    ///   - x: The distance of the finger from the left edge of the stage in points.
    ///   - scene: What plays.
    ///   - camera: The view of the song.
    /// - Returns: The gesture.
    func tap(atX x: Double, in scene: NotesCamera.Scene, through camera: NotesCamera) -> StageGesture {
        guard scene.loop == nil, scene.restingLoop == nil else {
            return .toggleLoop
        }
        let index: Int = bar(at: camera.position(atX: x))
        return .perform(.goTo(Position(sixteenths: bars.isEmpty ? 0 : bars[index].lowerBound)))
    }

    /// Returns which bars a finger changes that moves to the side, or nothing if it changes none.
    private func start(
        of marking: StageFinger.Marking,
        in scene: NotesCamera.Scene,
        through camera: NotesCamera
    ) -> LoopPull.Start? {
        let x: Double = marking.start.x
        if let loop: Range<Double> = scene.loop ?? scene.restingLoop {
            let grip: LoopGrip = .init(ends: camera.x(of: loop), outerReach: Self.endReach)
            let way: Double = scene.loop == nil ? 0 : marking.point.x - x
            if let side: LoopGrip.Side = grip.side(at: x, movingBy: way) {
                return LoopPull.Start(bars: indices(of: loop), side: side)
            }
        }
        let bar: Int = bar(at: camera.position(atX: x))
        return scene.loop == nil ? LoopPull.Start(bars: bar..<bar + 1, side: nil) : nil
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
