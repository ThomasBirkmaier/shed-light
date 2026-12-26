import Foundation

/// A picture of the song that fingers move: turns touches into what the drummer wants.
///
/// It knows no screen. Every place counts in points from the upper left corner of the picture.
protocol FingerSurface: AnyObject {
    /// Takes what the drummer wants.
    var send: (StageGesture) -> Void { get set }
    /// Lets the drummer feel that a bar came to the loop or left it.
    var tick: () -> Void { get set }
    /// The left and the right edge of the screen, where a finger cannot go on.
    var screen: ClosedRange<Double> { get set }

    /// Takes a finger that goes down.
    func begin(_ id: Int, at point: CGPoint, time: TimeInterval)

    /// Follows a finger.
    func move(_ id: Int, to point: CGPoint, time: TimeInterval)

    /// Does what a finger did when it leaves the picture.
    func end(_ id: Int, time: TimeInterval)

    /// Takes back what the fingers do, because something else needs them.
    func cancel()
}
