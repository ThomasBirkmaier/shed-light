import Foundation
import PracticeCore

/// The line of the song as something that fingers move: turns touches into a view of the song and into what the drummer
/// wants.
final class SongLineSurface: FingerSurface {
    var send: (StageGesture) -> Void = { _ in
        // Set by the view that shows the line.
    }
    var tick: () -> Void = {
        // Set by the view that shows the line.
    }
    /// The state of practicing that the line shows.
    var session: PracticeSession?
    /// The lower edge of the drawing, below which the numbers and the names stand.
    var base: Double = 0

    /// Decides which part of the song the line shows, or nothing without a song.
    private(set) var camera: SongLineCamera?

    /// What played in the last frame.
    private var scene: SongLineScene?
    /// The places of all fingers.
    private var fingers: Fingers = .init()
    /// What the fingers do, or nothing without a finger.
    private var finger: SongLineFinger?
    /// The state of practicing when the finger went down.
    private var touch: SongLineTouch?
    /// What the drummer gets when the finger leaves the line now, or nothing if it shows nothing yet.
    private var action: PracticeAction?
    /// How long the finger with an end of the loop has been at an edge of the line, in seconds.
    private var edgeTime: TimeInterval = 0

    /// The left and the right end of the line that grows out of a resting finger until its bars repeat, in points, or
    /// nothing if none does.
    var growingLine: Range<Double>? {
        guard case .rests(let resting) = finger, let camera: SongLineCamera else {
            return nil
        }
        return resting.growingLine(in: camera)
    }

    /// Shows a song on a line of some width.
    func show(_ session: PracticeSession, width: Double, scene: SongLineScene) {
        cancel()
        self.session = session
        self.scene = scene
        let layout: SongLineLayout = .init(
            width: width,
            sectionLengths: session.song.sections.map(\.bars.count)
        )
        camera = SongLineCamera(layout: layout, scene: scene)
    }

    /// Moves on to the next frame.
    ///
    /// - Parameters:
    ///   - scene: What plays now.
    ///   - time: The time since the last frame in seconds.
    ///   - hasMotion: Whether the parts of the line glide to a new place.
    func follow(_ scene: SongLineScene, after time: TimeInterval, hasMotion: Bool) {
        self.scene = scene
        switch finger {
        case .holds, .pulls:
            changeBars(after: time)

        case .rests(var resting):
            resting.time += time
            finger = .rests(resting)
            if let hold: SongLineTouch.Hold = resting.heldBars {
                self.hold(hold, at: resting.start)
            }

        case .looks, .pinches, .scrubs, nil:
            break
        }
        camera?.follow(scene, after: hasMotion ? time : nil)
    }

    func begin(_ id: Int, at point: CGPoint, time _: TimeInterval) {
        fingers.add(id, at: point)
        guard let session: PracticeSession, let camera: SongLineCamera else {
            return
        }
        if fingers.count == 1 {
            let new: SongLineTouch = .init(session: session)
            touch = new
            let hit: SongLineHit = hit(in: camera)
            let hold: SongLineTouch.Hold? =
                hit.canHold(at: point) ? new.hold(at: camera.place(atX: point.x)) : nil
            finger = .rests(SongLineFinger.Resting(start: point, grip: hit.grip(atX: point.x), hold: hold))
        } else if let pinch: Pinch = fingers.pinch {
            giveUp()
            finger = .pinches(distance: pinch.distance, barWidth: camera.motion.barWidth)
        }
    }

    func move(_ id: Int, to point: CGPoint, time _: TimeInterval) {
        guard fingers.move(id, to: point), let camera: SongLineCamera else {
            return
        }
        switch finger {
        case .holds(var holding):
            holding.move(to: point)
            finger = .holds(holding)
            changeBars(after: 0)

        case .looks(let center, let x):
            self.camera?.look(at: center - (point.x - x) / camera.motion.barWidth)

        case .pinches(let distance, let barWidth):
            pinch(from: distance, barWidth: barWidth)

        case .pulls(let side, let grip, _):
            finger = .pulls(side, grip: grip, point: point)
            changeBars(after: 0)

        case .rests(let resting):
            if resting.isLeft(at: point) {
                start(resting, to: point.x)
                move(id, to: point, time: 0)
            }

        case .scrubs(let place, let x):
            scrub(from: place, by: point.x - x)

        case nil:
            break
        }
    }

    func end(_ id: Int, time _: TimeInterval) {
        guard fingers.remove(id), let finger: SongLineFinger else {
            return
        }
        switch finger {
        case .rests(let resting):
            tap(at: resting.start)

        case .scrubs:
            send(.endScrub)

        case .holds, .pulls:
            camera?.endLook()
            send(action.map(StageGesture.perform) ?? .cancel)

        case .looks, .pinches:
            break
        }
        letGo()
    }

    func cancel() {
        fingers.removeAll()
        giveUp()
    }

    /// Takes back what the finger showed.
    private func giveUp() {
        if case .scrubs = finger {
            send(.endScrub)
        } else if action != nil {
            send(.cancel)
        }
        letGo()
    }

    /// Forgets the finger.
    private func letGo() {
        finger = nil
        action = nil
        touch = nil
        edgeTime = 0
        camera?.isHeld = false
    }

    /// Returns what finds out about the places on the line.
    private func hit(in camera: SongLineCamera) -> SongLineHit {
        SongLineHit(camera: camera, loop: scene?.loop, base: base)
    }

    /// Does what a tap means at its place.
    private func tap(at point: CGPoint) {
        guard let touch: SongLineTouch, let camera: SongLineCamera else {
            return
        }
        self.camera?.endLook()
        if let tapped: PracticeAction = hit(in: camera).action(ofTapAt: point, touch: touch) {
            send(.perform(tapped))
        }
    }

    /// Makes the bars wider or narrower with two fingers that had a distance when a bar had a width.
    private func pinch(from distance: Double, barWidth: Double) {
        if let pinch: Pinch = fingers.pinch {
            camera?.setBarWidth(barWidth * pinch.distance / distance, at: pinch.x)
        }
    }

    /// Finds out what a finger does that starts to move to a distance from the left edge: it takes an end of the loop,
    /// moves through the song, or looks at another part of it while a loop repeats.
    private func start(_ resting: SongLineFinger.Resting, to x: Double) {
        guard let camera: SongLineCamera, let scene: SongLineScene else {
            return
        }
        if let grip: LoopGrip = resting.grip, let side: LoopGrip.Side = grip.side(movingTo: x) {
            finger = .pulls(side, grip: grip, point: resting.start)
            self.camera?.isHeld = true
        } else {
            finger =
                scene.loop == nil
                ? .scrubs(place: scene.place, x: resting.start.x)
                : .looks(center: camera.motion.center, x: resting.start.x)
        }
    }

    /// Makes the bars under a finger repeat that has rested long enough.
    private func hold(_ hold: SongLineTouch.Hold, at point: CGPoint) {
        finger = .holds(SongLineFinger.Holding(hold, at: point))
        camera?.isHeld = true
        camera?.show(Double(hold.bars.lowerBound)..<Double(hold.bars.upperBound))
        show(hold.action(for: hold.bars), at: point)
    }

    /// Moves through the song: the song goes with the finger, or the stick does if the whole song stands still.
    private func scrub(from start: Double, by distance: Double) {
        guard let camera: SongLineCamera, let song: Song = touch?.session.song else {
            return
        }
        let bars: Double = distance / camera.motion.barWidth
        let isWhole: Bool = camera.layout.showsAll(barWidth: camera.motion.barWidth)
        send(.scrub(song.position(atBarPlace: isWhole ? start + bars : start - bars)))
    }

    /// Lets the loop follow a finger that changes its bars.
    private func changeBars(after time: TimeInterval) {
        guard let touch: SongLineTouch else {
            return
        }
        if case .holds(let holding) = finger, holding.isMoving {
            let end: Double = holding.point.x
            let bars: Range<Int> = pull(to: end, fingerAt: end, after: time) { place in
                touch.widen(holding.hold, to: place)
            }
            show(holding.hold.action(for: bars), at: holding.point)
        } else if case .pulls(let side, let grip, let point) = finger {
            let end: Double = grip.place(of: side, fingerAt: point.x)
            let bars: Range<Int> = pull(to: end, fingerAt: point.x, after: time) { place in
                touch.pull(side, to: place)
            }
            show(touch.action(forPulled: bars), at: point)
        }
    }

    /// Shows the bars that a finger makes repeat; at the edge of the line the loop grows, and the view with it.
    ///
    /// - Parameters:
    ///   - end: The distance of the end of the loop from the left edge.
    ///   - x: The distance of the finger from the left edge.
    ///   - time: The time since the last step in seconds.
    ///   - bars: Returns the bars that repeat if this end lies at a place in the song.
    /// - Returns: The bars that repeat now.
    private func pull(
        to end: Double,
        fingerAt x: Double,
        after time: TimeInterval,
        bars: (Double) -> Range<Int>
    ) -> Range<Int> {
        guard let camera: SongLineCamera else {
            return bars(0)
        }
        edgeTime = LoopPull.edgeTime(edgeTime, after: time, at: x, ofWidth: camera.layout.width)
        let pull: LoopPull = .init(
            at: end,
            ofWidth: camera.layout.width,
            in: camera.visible,
            until: Double(camera.layout.barCount),
            after: time,
            restingAtEdgeFor: edgeTime
        ) { place in
            let marked: Range<Int> = bars(place)
            return Double(marked.lowerBound)..<Double(marked.upperBound)
        }
        self.camera?.pull(to: pull.view)
        return bars(pull.place)
    }

    /// Shows what the drummer gets when the finger leaves the line now.
    private func show(_ new: PracticeAction, at point: CGPoint?) {
        if new != action {
            action = new
            tick()
            send(.preview(new, finger: point))
        }
    }
}
