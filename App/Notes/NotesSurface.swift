import Foundation
import Notation
import PracticeCore

/// The notes as a surface that fingers move: turns touches into a view of the song and into what the drummer wants.
final class NotesSurface: RollingSurface {
    /// How far below the upper edge of the notes a finger still takes the line above them, in points.
    private static let lineReach: Double = 40
    /// How far a finger moves up to make the notes about three times larger, in points: upright and on the side.
    private static let uprightZoomWay: Double = 110
    private static let wideZoomWay: Double = 75

    var send: (StageGesture) -> Void = { _ in
        // Set by the view that shows the notes.
    }
    var tick: () -> Void = {
        // Set by the view that shows the notes.
    }
    var screen: ClosedRange<Double> = 0...0
    /// The upper edge of the notes.
    var top: Double = 0

    /// Decides which part of the song the stage shows, or nothing without a song.
    private(set) var camera: NotesCamera?
    /// The notes that roll on after a finger left them, or nothing if they stand.
    var roll: NotesRoll?
    /// The time to which a finger moved the song, or nothing if none did.
    var scrubbedPlace: Double?

    /// The line above the notes.
    private var line: NotesLine = .init(bars: [])
    /// How far a finger moves up to make the notes about three times larger.
    private var zoomWay: Double = NotesSurface.uprightZoomWay
    /// What played in the last frame.
    private var scene: NotesCamera.Scene?
    /// The places of all fingers.
    private var fingers: Fingers = .init()
    /// What the fingers do, or nothing without a finger.
    private var finger: StageFinger?

    /// The distance of the stick from the left edge of the screen while the notes flow below it, in points.
    var stickPlace: Double { (camera?.stickPlace ?? 0) - screen.lowerBound }

    var songEnd: Double { camera?.view.end ?? 0 }
    var leftTime: Double { camera?.window.lowerBound ?? 0 }

    /// Tells whether a finger marks bars or looks at another part of a loop.
    ///
    /// In the whole song, the notes stay below the stick, also while a finger moves them.
    private var holdsNotes: Bool {
        switch finger {
        case .marks:
            true

        case .moves, .pinches, .zooms:
            scene?.loop != nil

        case .rests, nil:
            false
        }
    }

    /// Shows a song on a stage, or the same song on another stage.
    ///
    /// - Parameters:
    ///   - song: The song.
    ///   - stage: The place where the notes stand.
    ///   - style: The style of the notes.
    ///   - scene: What plays.
    ///   - zoom: How many times larger than usual the drummer wanted the notes of the whole song the last time, or
    ///     nothing to keep the view of the song.
    func show(
        _ song: NotedSong,
        on stage: Stage,
        style: NotationStyle,
        scene: NotesCamera.Scene,
        zoom: Double?
    ) {
        let view: StageView = .init(of: song, on: stage, style: style)
        line = NotesLine(bars: song.measures.map(\.range))
        zoomWay = stage.isWide ? Self.wideZoomWay : Self.uprightZoomWay
        self.scene = scene
        if let zoom: Double {
            cancel()
            camera = NotesCamera(view: view, scene: scene, zoom: zoom)
        } else {
            camera?.setView(view)
        }
    }

    /// Shows the same song on a stage that got wider or narrower while the drummer looks at it.
    func setWidth(of song: NotedSong, on stage: Stage, style: NotationStyle) {
        camera?.setWidth(StageView(of: song, on: stage, style: style))
    }

    /// Moves on to the next frame.
    ///
    /// - Parameters:
    ///   - scene: What plays now.
    ///   - time: The time since the last frame in seconds.
    ///   - hasMotion: Whether the notes glide to another part of the song.
    func follow(_ scene: NotesCamera.Scene, after time: TimeInterval, hasMotion: Bool) {
        if scrubbedPlace == nil, let old: NotesCamera.Scene = self.scene, scene.hasOtherView(than: old) {
            // The notes go to another place now and do not roll away from it.
            roll = nil
        }
        self.scene = scene
        forgetScrub(unless: scene.isScrubbed)
        camera?.isHeld = holdsNotes
        camera?.follow(scene, after: hasMotion ? time : nil)
        if case .marks(let marking) = finger, marking.action != nil {
            mark(with: marking, after: time)
        }
        rollOn(for: time)
    }

    func begin(_ id: Int, at point: CGPoint, time _: TimeInterval) {
        fingers.add(id, at: point)
        if fingers.count == 1 {
            let stopsRoll: Bool = roll?.isFast == true
            roll = nil
            finger =
                point.y < top + Self.lineReach
                ? .marks(StageFinger.Marking(start: point, point: point))
                : .rests(StageFinger.Resting(start: point, stopsRoll: stopsRoll))
        } else if let pinch: Pinch = fingers.pinch {
            if case .marks(let marking) = finger, marking.action != nil {
                send(.cancel)
            }
            endScrub()
            camera?.startZoom()
            finger = .pinches(pinch)
        }
    }

    func move(_ id: Int, to point: CGPoint, time: TimeInterval) {
        guard fingers.move(id, to: point) else {
            return
        }
        switch finger {
        case .marks(var marking):
            marking.point = point
            if marking.isZooming {
                start(.zooms(StageFinger.Zooming(start: marking.start, y: point.y)))
            } else if marking.isMarking {
                mark(with: marking, after: 0)
            }

        case .moves(var moving):
            let way: Double = moving.move(to: point.x, at: time)
            finger = .moves(moving)
            shift(by: way)

        case .pinches(let old):
            zoom(from: old)

        case .rests(let resting):
            if let next: StageFinger = resting.finger(at: point, time: time) {
                start(next)
            }

        case .zooms(let zooming):
            zoom(with: zooming, to: point, time: time)

        case nil:
            break
        }
    }

    func end(_ id: Int, time: TimeInterval) {
        let wasLast: Bool = fingers.remove(id)
        if case .pinches = finger, let pinch: Pinch = fingers.pinch {
            // One of three fingers left, and the distance of the others counts from now on.
            finger = .pinches(pinch)
        }
        guard wasLast, let finger: StageFinger else {
            return
        }
        self.finger = nil
        switch finger {
        case .marks(let marking):
            endMarking(marking)

        case .moves(let moving):
            roll = NotesRoll(speed: moving.speed, restingFor: time - moving.time)
            if roll == nil {
                endScrub()
            }

        case .pinches, .zooms:
            endZoom()

        case .rests(let resting):
            if resting.stopsRoll {
                endScrub()
            } else {
                send(.tap(time: time))
            }
        }
    }

    func cancel() {
        switch finger {
        case .marks(let marking) where marking.action != nil:
            send(.cancel)

        case .pinches, .zooms:
            endZoom()

        default:
            break
        }
        fingers.removeAll()
        finger = nil
        roll = nil
        endScrub()
    }

    /// Lets the finger do something that it did not do before.
    private func start(_ next: StageFinger) {
        if case .zooms = next {
            endScrub()
            camera?.startZoom()
        }
        finger = next
    }

    /// Keeps the size that the fingers gave the notes.
    private func endZoom() {
        camera?.endZoom()
        if let zoom: Double = camera?.zoom {
            send(.zoom(zoom))
        }
    }

    /// Makes the notes larger or smaller with two fingers.
    private func zoom(from old: Pinch) {
        if let pinch: Pinch = fingers.pinch {
            camera?.zoom(by: pinch.distance / old.distance, at: pinch.x)
            finger = .pinches(pinch)
        }
    }

    /// Makes the notes larger or smaller with a finger that moves up or down, or moves them if it went to the side.
    private func zoom(with zooming: StageFinger.Zooming, to point: CGPoint, time: TimeInterval) {
        guard !zooming.turnsAside(at: point) else {
            camera?.undoZoom()
            finger = .moves(StageFinger.Moving(x: point.x, time: time))
            return
        }
        var next: StageFinger.Zooming = zooming
        camera?.zoom(by: exp(next.move(to: point.y) / zoomWay), at: zooming.start.x)
        finger = .zooms(next)
    }

    /// Marks the bars up to the finger on the line above the notes.
    private func mark(with marking: StageFinger.Marking, after time: TimeInterval) {
        guard let camera: NotesCamera, let scene: NotesCamera.Scene, !line.bars.isEmpty else {
            return
        }
        var next: StageFinger.Marking = marking
        if !marking.hasMoved {
            next.hasMoved = true
            next.pull = line.pull(by: marking, in: scene, through: camera)
        }
        let margin: Double = camera.view.margin
        next.pull?.pull.move(
            to: marking.point.x - margin,
            on: screen.lowerBound - margin...screen.upperBound - margin,
            after: time
        )
        if let part: Range<Double> = next.pull?.pull.view {
            self.camera?.pull(to: part)
        }
        if let action: PracticeAction = next.action, action != marking.action {
            tick()
            send(.preview(action, finger: next.point))
        }
        finger = .marks(next)
    }

    /// Loops the bars that a finger marked on the line above the notes, or does what its tap means.
    private func endMarking(_ marking: StageFinger.Marking) {
        if marking.pull?.pull.isUnchanged == true {
            send(.cancel)
        } else if let action: PracticeAction = marking.action {
            send(.perform(action))
        } else if !marking.hasMoved, let camera: NotesCamera {
            send(.perform(.toggleLoop(line.place(atX: marking.start.x, through: camera))))
        }
    }

    func shift(by way: Double) {
        guard let camera: NotesCamera, let scene: NotesCamera.Scene else {
            return
        }
        let time: Double = way / camera.scale
        if scene.loop == nil {
            // While the whole song stands still, the finger moves the stick.
            scrub(from: scene.position, by: camera.showsWholeSong ? time : -time)
        } else {
            self.camera?.look(by: -time)
        }
    }
}
