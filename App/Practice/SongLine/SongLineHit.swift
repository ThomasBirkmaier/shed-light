import CoreFoundation
import PracticeCore

/// Finds out what lies under a finger on the line of the song.
struct SongLineHit {
    /// How far a finger can miss a fill, and the number of a fill, in points.
    private static let fillReach: Double = 9
    private static let numberReach: Double = 16
    /// How far below the drawing a finger still rests on it, and how far below it the numbers end, in points.
    private static let drawingReach: Double = 2
    private static let numberHeight: Double = 24
    /// How far beside an end of the loop a finger still takes it, in points.
    private static let endReach: Double = 26
    /// How far within the loop a resting finger still seems to take an end: in points, and as a share of a short loop.
    private static let innerReach: Double = 6
    private static let innerShare: Double = 0.2

    /// The view of the line.
    let camera: SongLineCamera
    /// The bars that repeat, or nothing if the whole song does.
    let loop: Range<Double>?
    /// The lower edge of the drawing, below which the numbers and the names stand, in points.
    let base: Double

    /// Tells whether a finger is on the drawing, and not on the numbers and the names below it.
    func isOnDrawing(_ point: CGPoint) -> Bool {
        point.y <= base + Self.drawingReach
    }

    /// Returns what decides about the ends of the loop for a finger at a distance from the left edge in points, or
    /// nothing if the whole song repeats.
    func grip(atX x: Double) -> LoopGrip? {
        loop.map { loop in
            LoopGrip(
                ends: camera.x(of: loop),
                outerReach: Self.endReach,
                start: x
            )
        }
    }

    /// Tells whether a finger that rests at its place can make bars repeat, because it is not at an end of the loop.
    func canHold(at point: CGPoint) -> Bool {
        guard let grip: LoopGrip = grip(atX: point.x), grip.isNearLoop else {
            return isOnDrawing(point)
        }
        let inside: Double = min(Self.innerReach, grip.ends.length * Self.innerShare)
        let middle: Range<Double> = grip.ends.lowerBound + inside..<grip.ends.upperBound - inside
        return isOnDrawing(point) && middle.contains(point.x)
    }

    /// Returns what a tap means at its place, or nothing beside the song.
    func action(ofTapAt point: CGPoint, touch: SongLineTouch) -> PracticeAction? {
        let place: Double = camera.place(atX: point.x)
        let barWidth: Double = camera.motion.barWidth
        guard !isOnDrawing(point) else {
            return touch.tap(at: place, reach: Self.fillReach / barWidth)
        }
        let isNumber: Bool = point.y < base + Self.numberHeight
        let number: PracticeAction? =
            isNumber ? touch.tapNumber(at: place, reach: Self.numberReach / barWidth) : nil
        return number ?? touch.tapName(at: place)
    }
}
