import Foundation
import Notation
import PracticeCore

/// The notes as a surface that fingers move: turns touches into a view of the song and into what the drummer wants.
final class NotesSurface: FingerSurface {
    /// How far below the upper edge of the notes a finger still takes the line above them, in points.
    private static let lineReach: Double = 40
    /// How far a finger moves up to make the notes about three times larger, in points: upright and on the side.
    private static let uprightZoomWay: Double = 110
    private static let wideZoomWay: Double = 75
    /// The distance from the end of the song at which the last place of it lies, in sixteenth notes.
    private static let lastStep: Double = 0.02

    var send: (StageGesture) -> Void = { _ in
        // Set by the view that shows the notes.
    }
    var tick: () -> Void = {
        // Set by the view that shows the notes.
    }
    /// The upper edge of the notes.
    var top: Double = 0

    /// Decides which part of the song the stage shows, or nothing without a song.
    private(set) var camera: NotesCamera?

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
    /// The notes that roll on after a finger left them, or nothing if they stand.
    private var roll: NotesRoll?
    /// The place to which a finger moved the song, in sixteenth notes from its start, or nothing if none did.
    private var scrubbedPlace: Double?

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

    /// Moves on to the next frame.
    ///
    /// - Parameters:
    ///   - scene: What plays now.
    ///   - time: The time since the last frame in seconds.
    ///   - hasMotion: Whether the notes glide to another part of the song.
    func follow(_ scene: NotesCamera.Scene, after time: TimeInterval, hasMotion: Bool) {
        self.scene = scene
        if scrubbedPlace != nil, !scene.isScrubbed {
            // Something else on the screen ended the way, such as the button that starts the song.
            scrubbedPlace = nil
            roll = nil
        }
        camera?.follow(scene, after: hasMotion ? time : nil)
        if case .marks(let marking) = finger, marking.bars != nil {
            mark(with: marking, after: time)
        }
        rollOn(for: time)
    }

    func begin(_ id: Int, at point: CGPoint, time _: TimeInterval) {
        fingers.add(id, at: point)
        camera?.isHeld = true
        if fingers.count == 1 {
            let stopsRoll: Bool = roll?.isFast == true
            roll = nil
            finger =
                point.y < top + Self.lineReach
                ? .marks(StageFinger.Marking(start: point, point: point))
                : .rests(StageFinger.Resting(start: point, stopsRoll: stopsRoll))
        } else if let pinch: Pinch = fingers.pinch {
            if case .marks(let marking) = finger, marking.bars != nil {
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
        guard fingers.remove(id), let finger: StageFinger else {
            return
        }
        self.finger = nil
        camera?.isHeld = false
        switch finger {
        case .marks(let marking):
            endMarking(marking)

        case .moves(let moving):
            roll = NotesRoll(speed: moving.speed, restingFor: time - moving.time)
            if roll == nil {
                endScrub()
            }

        case .pinches, .zooms:
            camera?.endZoom()
            if let zoom: Double = camera?.zoom {
                send(.zoom(zoom))
            }

        case .rests(let resting):
            if resting.stopsRoll {
                endScrub()
            } else {
                send(.tap(time: time))
            }
        }
    }

    func cancel() {
        if case .marks(let marking) = finger, marking.bars != nil {
            send(.cancel)
        }
        fingers.removeAll()
        finger = nil
        roll = nil
        camera?.isHeld = false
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
            next.job = line.job(of: marking, in: scene, through: camera)
        }
        if let part: Range<Double> = line.mark(with: &next, in: camera, after: time) {
            self.camera?.pull(to: part)
        }
        if let bars: Range<Int> = next.bars, bars != marking.bars {
            tick()
            send(.mark(bars, finger: next.point))
        }
        finger = .marks(next)
    }

    /// Loops the bars that a finger marked on the line above the notes, or does what its tap means.
    private func endMarking(_ marking: StageFinger.Marking) {
        if let bars: Range<Int> = marking.bars {
            send(.perform(.loopBars(bars)))
        } else if !marking.hasMoved, let camera: NotesCamera, let scene: NotesCamera.Scene {
            send(line.tap(atX: marking.start.x, in: scene, through: camera))
        }
    }

    /// Moves the notes to the right, or to the left if the way is negative.
    ///
    /// In the whole song this moves the place that plays; in a loop the drummer only looks around.
    private func shift(by way: Double) {
        guard let camera: NotesCamera, let scene: NotesCamera.Scene else {
            return
        }
        let time: Double = way / camera.scale
        guard scene.loop == nil else {
            self.camera?.look(by: -time)
            return
        }
        // While the whole song stands still, the finger moves the stick.
        let place: Double = (scrubbedPlace ?? scene.position) + (camera.showsWholeSong ? time : -time)
        let next: Double = place.clamped(to: 0...max(0, camera.view.end - Self.lastStep))
        scrubbedPlace = next
        send(.scrub(Position(sixteenths: next)))
    }

    /// Lets the notes roll on.
    private func rollOn(for time: TimeInterval) {
        guard var roll: NotesRoll, let camera: NotesCamera else {
            return
        }
        shift(by: roll.roll(for: time))
        self.roll = roll
        let last: Double = camera.view.end - Self.lastStep
        let isAtEnd: Bool =
            scrubbedPlace.map { place in place <= 0 || place >= last }
            ?? (self.camera?.window == camera.window)
        if roll.isOver || isAtEnd {
            self.roll = nil
            endScrub()
        }
    }

    /// Lets the song go on at the place to which a finger moved it.
    private func endScrub() {
        if scrubbedPlace != nil {
            scrubbedPlace = nil
            send(.endScrub)
        }
    }
}
