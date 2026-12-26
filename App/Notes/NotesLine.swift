import Foundation
import Notation
import PracticeCore

/// The line above the notes, on which a finger marks bars.
struct NotesLine {
    /// What a finger does that has moved to the side.
    enum Job {
        /// It marks new bars from this one on, given by its index.
        case bars(anchor: Int)
        /// It moves an end of the loop, while the bar with this index at the other end stays.
        case side(LoopGrip.Side, grip: LoopGrip, anchor: Int)

        /// Returns the place that a finger at a distance from the left edge means, as such a distance.
        func place(fingerAt x: Double) -> Double {
            if case .side(let side, let grip, _) = self {
                return grip.place(of: side, fingerAt: x)
            }
            return x
        }
    }

    /// How far beside an end of a loop a finger still takes it, in points.
    private static let endReach: Double = 44
    /// A step from the line between two bars into one of them, in sixteenth notes.
    private static let step: Double = 0.02

    /// The times of the bars in sixteenth notes from the start of the song.
    let bars: [Range<Double>]

    /// Returns what a finger on the line does that moves to the side.
    ///
    /// It moves an end of the loop, also of one that repeated before. Only without a loop, it marks new bars elsewhere:
    /// a finger that misses an end would replace the loop by another one.
    ///
    /// - Parameters:
    ///   - marking: The finger.
    ///   - scene: What plays.
    ///   - camera: The view of the song.
    /// - Returns: The job, or nothing if the finger is not near an end of the loop.
    func job(
        of marking: StageFinger.Marking,
        in scene: NotesCamera.Scene,
        through camera: NotesCamera
    ) -> Job? {
        let x: Double = marking.start.x
        if let loop: Range<Double> = scene.loop ?? scene.restingLoop {
            let grip: LoopGrip = .init(
                ends: camera.x(of: loop),
                outerReach: Self.endReach,
                start: x
            )
            switch grip.side(movingTo: marking.point.x) {
            case .end:
                return .side(.end, grip: grip, anchor: bar(at: loop.lowerBound))

            case .start:
                return .side(.start, grip: grip, anchor: bar(at: loop.upperBound - Self.step))

            case nil:
                break
            }
        }
        return scene.loop == nil ? .bars(anchor: bar(at: camera.position(atX: x))) : nil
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

    /// Marks the bars up to the finger; at the edge of the stage the loop grows, and the view with it.
    ///
    /// - Parameters:
    ///   - marking: The finger, which takes the bars.
    ///   - camera: The view of the song.
    ///   - time: The time since the last step in seconds.
    /// - Returns: The part of the song that shows all of these bars, or nothing if the finger marks none.
    func mark(
        with marking: inout StageFinger.Marking,
        in camera: NotesCamera,
        after time: TimeInterval
    ) -> Range<Double>? {
        guard let job: Job = marking.job else {
            return nil
        }
        let x: Double = marking.point.x - camera.view.margin
        let width: Double = camera.view.room
        marking.edgeTime = LoopPull.edgeTime(marking.edgeTime, after: time, at: x, ofWidth: width)
        let pull: LoopPull = .init(
            at: job.place(fingerAt: marking.point.x) - camera.view.margin,
            ofWidth: width,
            in: camera.window,
            until: camera.view.end,
            after: time,
            restingAtEdgeFor: marking.edgeTime
        ) { place in
            let marked: Range<Int> = indices(for: job, at: place)
            return bars[marked.lowerBound].lowerBound..<bars[marked.upperBound - 1].upperBound
        }
        marking.bars = indices(for: job, at: pull.place)
        return pull.view
    }

    /// Returns the bars that a finger marks.
    ///
    /// An end that lies on the line between two bars takes the outer one, so that the loop also grows where it fills
    /// the stage and the finger cannot go beyond it.
    ///
    /// - Parameters:
    ///   - job: What the finger does.
    ///   - place: The time under the finger.
    /// - Returns: The indices of the bars.
    private func indices(for job: Job, at place: Double) -> Range<Int> {
        switch job {
        case .bars(let anchor):
            let index: Int = bar(at: place)
            return min(index, anchor)..<max(index, anchor) + 1

        case .side(.end, _, let anchor):
            return anchor..<max(bar(at: place + Self.step), anchor) + 1

        case .side(.start, _, let anchor):
            return min(bar(at: place - Self.step), anchor)..<anchor + 1
        }
    }

    /// Returns the index of the bar that plays at a time, or of the nearest one.
    private func bar(at time: Double) -> Int {
        max(0, (bars.lastIndex { bar in bar.lowerBound <= time }) ?? 0)
    }
}
