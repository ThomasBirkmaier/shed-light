import Foundation
import PracticeCore

/// The picture of the notes and their recording as something that a finger moves.
///
/// The recording stands in the upper half: whoever takes it moves through the song. The notes stand in the lower half:
/// whoever takes them shifts them against the recording.
final class MatchSurface: FingerSurface {
    /// How far the finger moves until its direction counts, in points.
    private static let looseness: Double = 7
    /// The way up or down in points that changes the size of the picture by the factor e.
    private static let zoomWay: Double = 110
    private static let lowZoomWay: Double = 75
    /// The height of the picture in points below which the shorter way holds.
    private static let lowHeight: Double = 200
    private static let millisecondsPerSecond: Double = 1_000

    var send: (StageGesture) -> Void = { _ in
        // Set by the view that shows the picture.
    }
    var tick: () -> Void = {
        // Nothing snaps here, so there is nothing to feel.
    }
    var screen: ClosedRange<Double> = 0...0
    /// Tells the tempo of the song, or nothing without a song.
    var song: Song?
    /// Decides what the picture shows.
    var camera: MatchCamera = .init()

    /// The finger that came first; the others do nothing.
    private var identifier: Int?
    /// What the finger does, or nothing without one.
    private var finger: MatchFinger?

    func begin(_ id: Int, at point: CGPoint, time _: TimeInterval) {
        if finger == nil {
            identifier = id
            finger = .rests(start: point)
        }
    }

    func move(_ id: Int, to point: CGPoint, time _: TimeInterval) {
        guard id == identifier else {
            return
        }
        switch finger {
        case .rests(let start):
            if hypot(point.x - start.x, point.y - start.y) >= Self.looseness {
                finger = job(from: start, to: point)
            }

        case .scrubs(let second, let x):
            scrub(to: second - (point.x - x) / camera.scale)

        case .shifts(_, let x):
            let seconds: Double = (point.x - x) / camera.scale
            let shift: Int = .init((seconds * Self.millisecondsPerSecond).rounded())
            finger = .shifts(milliseconds: shift, x: x)
            send(.preview(.moveStrokes(.milliseconds(shift)), finger: point))

        case .zooms(let scale, let y):
            let way: Double = camera.size.height < Self.lowHeight ? Self.lowZoomWay : Self.zoomWay
            camera.scale = (scale * exp((y - point.y) / way)).clamped(to: MatchCamera.scales)

        case nil:
            break
        }
    }

    func end(_ id: Int, time: TimeInterval) {
        guard id == identifier else {
            return
        }
        switch finger {
        case .rests:
            send(.tap(time: time))

        case .scrubs:
            send(.endScrub)

        case .shifts(let shift, _):
            send(.perform(.moveStrokes(.milliseconds(shift))))

        case .zooms, nil:
            break
        }
        letGo()
    }

    func cancel() {
        switch finger {
        case .scrubs:
            send(.endScrub)

        case .shifts:
            send(.cancel)

        case .rests, .zooms, nil:
            break
        }
        letGo()
    }

    /// Forgets the finger.
    private func letGo() {
        identifier = nil
        finger = nil
    }

    /// Finds out what a finger does that starts to move.
    private func job(from start: CGPoint, to point: CGPoint) -> MatchFinger {
        guard abs(point.x - start.x) > abs(point.y - start.y) else {
            return .zooms(scale: camera.scale, y: point.y)
        }
        return start.y < camera.middle
            ? .scrubs(second: camera.scene.place, x: point.x) : .shifts(milliseconds: 0, x: point.x)
    }

    /// Moves through the song to a moment, given in seconds, or to the nearest one that the song has.
    ///
    /// The end itself belongs to no round, so a song that plays would start anew there.
    private func scrub(to second: Double) {
        if let song: Song {
            let last: Double = max(0, song.end.sixteenths - NotesRoll.endSpace)
            let place: Position = song.tempoMap.position(atSeconds: second.clamped(to: 0...song.duration))
            send(.scrub(min(place, Position(sixteenths: last))))
        }
    }
}
