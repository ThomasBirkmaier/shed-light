import Foundation
import PracticeCore

/// The line of the song as something that a finger uses: a tap loops a section, and a finger that moves goes through
/// the song.
///
/// It makes no other loop. A finger marks bars above the notes, where the drummer sees each of them.
final class SongLineSurface: RollingSurface {
    /// How far a finger moves until it does not tap any more, in points.
    private static let looseness: Double = 7

    var send: (StageGesture) -> Void = { _ in
        // Set by the view that shows the line.
    }
    var tick: () -> Void = {
        // Set by the view that shows the line, but a finger marks no bars here.
    }
    var screen: ClosedRange<Double> = 0...0
    /// The state of practicing that the line shows.
    var session: PracticeSession?

    /// Decides which part of the song the line shows, or nothing without a song.
    private(set) var camera: SongLineCamera?
    /// The line that rolls on after a finger left it, or nothing if it stands.
    var roll: NotesRoll?
    /// The time to which a finger moved the song, or nothing if none did.
    var scrubbedPlace: Double?

    /// What played in the last frame.
    private var scene: SongLineScene = .start
    /// The places of all fingers.
    private var fingers: Fingers = .init()
    /// What the finger does, or nothing if there is none or if a second one came.
    private var finger: SongLineFinger?

    var songEnd: Double { camera?.layout.end ?? 0 }
    var leftTime: Double { camera?.motion.start ?? 0 }

    /// Shows a song on a line of some width.
    func show(_ session: PracticeSession, width: Double, scene: SongLineScene) {
        cancel()
        self.session = session
        self.scene = scene
        let layout: SongLineLayout = .init(width: width, end: session.song.end.sixteenths)
        camera = SongLineCamera(layout: layout, scene: scene, left: -screen.lowerBound)
    }

    /// Shows the same song on a line that got wider or narrower while the drummer looks at it.
    func setWidth(_ width: Double) {
        if let end: Double = camera?.layout.end {
            camera?.setLayout(SongLineLayout(width: width, end: end))
        }
    }

    /// Moves on to the next frame.
    ///
    /// - Parameters:
    ///   - scene: What plays now.
    ///   - time: The time since the last frame in seconds.
    ///   - hasMotion: Whether the parts of the line glide to a new place.
    func follow(_ scene: SongLineScene, after time: TimeInterval, hasMotion: Bool) {
        self.scene = scene
        forgetScrub(unless: scene.isScrubbed)
        camera?.left = -screen.lowerBound
        camera?.follow(scene, after: hasMotion ? time : nil)
        rollOn(for: time)
    }

    func begin(_ id: Int, at point: CGPoint, time _: TimeInterval) {
        fingers.add(id, at: point)
        let stopsRoll: Bool = roll?.isFast == true
        roll = nil
        if fingers.count == 1 {
            finger = .rests(StageFinger.Resting(start: point, stopsRoll: stopsRoll))
        } else {
            finger = nil
            endScrub()
        }
    }

    func move(_ id: Int, to point: CGPoint, time: TimeInterval) {
        guard fingers.move(id, to: point) else {
            return
        }
        switch finger {
        case .moves(var moving):
            let way: Double = moving.move(to: point.x, at: time)
            finger = .moves(moving)
            shift(by: way)

        case .rests(let resting):
            if hypot(point.x - resting.start.x, point.y - resting.start.y) >= Self.looseness {
                finger = .moves(StageFinger.Moving(x: point.x, time: time))
            }

        case nil:
            break
        }
    }

    func end(_ id: Int, time: TimeInterval) {
        guard fingers.remove(id), let finger: SongLineFinger else {
            return
        }
        self.finger = nil
        switch finger {
        case .moves(let moving):
            roll = NotesRoll(speed: moving.speed, restingFor: time - moving.time)
            if roll == nil {
                endScrub()
            }

        case .rests(let resting):
            endScrub()
            if !resting.stopsRoll {
                tap(at: resting.start)
            }
        }
    }

    func cancel() {
        fingers.removeAll()
        finger = nil
        roll = nil
        endScrub()
    }

    func shift(by way: Double) {
        guard let layout: SongLineLayout = camera?.layout else {
            return
        }
        let time: Double = way / layout.scale
        if scene.loop == nil {
            // While the whole song stands still, the finger moves the stick.
            scrub(from: scene.place, by: layout.showsAll ? time : -time)
        } else {
            camera?.look(by: -time)
        }
    }

    /// Loops the section at a place, or lets go of it if it already repeats.
    private func tap(at point: CGPoint) {
        guard let session: PracticeSession, let place: Double = camera?.place(atX: point.x),
            place >= 0, place < songEnd
        else {
            return
        }
        let index: Int = session.song.sectionIndex(at: Position(sixteenths: place))
        let isLooped: Bool = session.stage == .section && session.sectionIndex == index
        send(.perform(isLooped ? .setStage(.song) : .selectSection(index)))
    }
}
