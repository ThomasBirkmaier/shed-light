import Foundation
import Notation
import PracticeCore

@testable import ShedLight

/// The notes and the line of the song without a display, so that fingers can move them in a test.
final class PracticeTable {
    /// The size of the notes and the width of the line in points.
    enum Placement {
        /// An iPhone on its side.
        case onItsSide
        /// An upright iPhone that is so small that the line of the song has no room for the whole song.
        case small
        /// An upright iPhone.
        case upright

        /// The size of the notes.
        var stage: Stage {
            switch self {
            case .onItsSide:
                Stage(width: PracticeTable.widthOnItsSide, height: PracticeTable.heightOnItsSide)

            case .small:
                Stage(width: PracticeTable.smallWidth, height: PracticeTable.uprightHeight)

            case .upright:
                Stage(width: PracticeTable.uprightWidth, height: PracticeTable.uprightHeight)
            }
        }

        /// The width of the line of the song.
        var lineWidth: Double {
            switch self {
            case .onItsSide:
                PracticeTable.lineWidthOnItsSide

            case .small:
                PracticeTable.smallLineWidth

            case .upright:
                PracticeTable.uprightLineWidth
            }
        }
    }

    /// The size of the notes and the width of the line of the song on a large iPhone, in points.
    private static let widthOnItsSide: Double = 654
    private static let heightOnItsSide: Double = 246
    private static let lineWidthOnItsSide: Double = 716
    private static let uprightWidth: Double = 420
    private static let uprightHeight: Double = 380
    private static let uprightLineWidth: Double = 440
    private static let smallWidth: Double = 355
    private static let smallLineWidth: Double = 375
    /// The distance between the left edges of the line and the notes in points.
    private static let notesLeft: Double = 10
    /// The names of two fingers.
    private static let leftFinger: Int = 1
    private static let rightFinger: Int = 2
    /// Where two fingers make the notes smaller, how far they are apart, how much closer they get, and how often.
    private static let pinchPlace: Double = 200
    private static let pinchDistance: Double = 300
    private static let pinchFactor: Double = 0.2
    private static let pinchCount: Int = 5
    /// The time between two frames in seconds.
    private static let frame: TimeInterval = 0.01

    /// The song with its player.
    let rehearsal: Rehearsal = .init()
    /// The notes.
    let notes: NotesSurface = .init()
    /// The line of the song.
    let line: SongLineSurface = .init()
    /// Tells whether the pictures glide to another place.
    var hasMotion: Bool = true
    /// How often a finger made the drummer feel something.
    private(set) var tickCount: Int = 0

    /// What the screens show.
    var model: PracticeModel { rehearsal.model }
    /// The state of practicing.
    var session: PracticeSession { model.session }
    /// The song.
    var song: PracticeCore.Song { model.session.song }
    /// What the drummer hears now.
    var playerPhase: Moment.Phase { rehearsal.player.moment(at: rehearsal.clock.time).phase }
    /// The view of the notes.
    var camera: NotesCamera {
        guard let view: NotesCamera = notes.camera else {
            preconditionFailure("The table shows no song.")
        }
        return view
    }
    /// The view of the line of the song.
    var lineCamera: SongLineCamera {
        guard let view: SongLineCamera = line.camera else {
            preconditionFailure("The table shows no song.")
        }
        return view
    }

    /// The distance of the stick from the left edge of the screen, on the notes and on the line of the song.
    var sticks: (notes: Double, line: Double) {
        let place: Double = model.place.sixteenths
        return (camera.x(of: place) + Self.notesLeft, lineCamera.x(of: place))
    }

    /// Puts a song on the screen of an iPhone.
    init(_ placement: Placement) {
        for surface: any FingerSurface in [notes, line] {
            surface.send = { [model = rehearsal.model] gesture in model.handle(gesture) }
            surface.tick = { [weak self] in self?.tickCount += 1 }
        }
        notes.show(
            model.picture.song,
            on: placement.stage,
            style: .blocks,
            scene: model.follow(at: 0).scene,
            zoom: 1
        )
        notes.screen = -Self.notesLeft...placement.lineWidth - Self.notesLeft
        line.screen = 0...placement.lineWidth
        showLine(on: placement)
        run(for: Self.frame)
    }

    /// Shows the present song on the line, also after it got longer or shorter.
    func showLine(on placement: Placement) {
        line.show(session, width: placement.lineWidth, scene: model.lineScene)
    }

    /// Turns the iPhone.
    func turn(to placement: Placement) {
        notes.show(
            model.picture.song,
            on: placement.stage,
            style: .blocks,
            scene: model.follow(at: rehearsal.clock.time).scene,
            zoom: nil
        )
        line.screen = 0...placement.lineWidth
        showLine(on: placement)
        run(for: Self.frame)
    }

    /// Gives the notes and the line of the song another width, as the controls beside them do.
    func setWidth(_ width: Double) {
        notes.setWidth(
            of: model.picture.song,
            on: Stage(width: width, height: Self.heightOnItsSide, isWide: true),
            style: .blocks
        )
        line.setWidth(width)
        showFrame()
    }

    /// Does what the drummer wants, and lets the screen settle.
    func send(_ actions: PracticeAction...) {
        for action: PracticeAction in actions {
            model.send(action)
        }
        run(for: 1)
    }

    /// Lets time pass while the screen follows the song.
    func run(for duration: TimeInterval) {
        let end: TimeInterval = rehearsal.clock.time + duration
        while rehearsal.clock.time < end {
            rehearsal.clock.time += Self.frame
            showFrame()
        }
    }

    /// Moves a finger from one place to another and takes it away.
    ///
    /// - Parameters:
    ///   - surface: What the finger moves.
    ///   - start: The place where the finger comes down.
    ///   - way: The way of the finger.
    ///   - duration: The time that the finger needs for the way, in seconds.
    ///   - rest: The time for which the finger rests at the end, in seconds.
    func drag(
        _ surface: any FingerSurface,
        from start: CGPoint,
        by way: CGSize,
        for duration: TimeInterval,
        resting rest: TimeInterval
    ) {
        press(surface, at: start)
        move(surface, from: start, by: way, for: duration)
        run(for: rest)
        lift(surface)
    }

    /// Puts a finger down.
    func press(_ surface: any FingerSurface, at point: CGPoint) {
        surface.begin(Self.leftFinger, at: point, time: rehearsal.clock.time)
    }

    /// Moves the finger that is down.
    func move(_ surface: any FingerSurface, from start: CGPoint, by way: CGSize, for duration: TimeInterval) {
        let count: Int = max(1, Int((duration / Self.frame).rounded()))
        for step: Int in 1...count {
            let share: Double = Double(step) / Double(count)
            run(for: Self.frame)
            surface.move(
                1,
                to: CGPoint(x: start.x + way.width * share, y: start.y + way.height * share),
                time: rehearsal.clock.time
            )
        }
    }

    /// Takes the finger away.
    func lift(_ surface: any FingerSurface) {
        surface.end(Self.leftFinger, time: rehearsal.clock.time)
        showFrame()
    }

    /// Taps a place.
    func tap(_ surface: any FingerSurface, at point: CGPoint) {
        press(surface, at: point)
        run(for: Self.frame)
        lift(surface)
    }

    /// Makes the notes so small that the whole song is in view.
    func showWholeSong() {
        let center: CGPoint = .init(x: Self.pinchPlace, y: Self.pinchPlace)
        for _: Int in 0..<Self.pinchCount {
            pinch(notes, at: center, distance: Self.pinchDistance, by: Self.pinchFactor)
        }
        run(for: 1)
    }

    /// Moves two fingers apart or towards each other.
    ///
    /// - Parameters:
    ///   - surface: What the fingers move.
    ///   - center: The middle between the fingers.
    ///   - distance: The distance of the fingers at the start in points.
    ///   - factor: How many times farther the fingers are apart at the end.
    func pinch(_ surface: any FingerSurface, at center: CGPoint, distance: Double, by factor: Double) {
        let left: CGPoint = .init(x: center.x - distance.half, y: center.y)
        let right: CGPoint = .init(x: center.x + distance.half, y: center.y)
        surface.begin(Self.leftFinger, at: left, time: rehearsal.clock.time)
        surface.begin(Self.rightFinger, at: right, time: rehearsal.clock.time)
        run(for: Self.frame)
        let reach: Double = distance.half * factor
        let leftEnd: CGPoint = .init(x: center.x - reach, y: center.y)
        let rightEnd: CGPoint = .init(x: center.x + reach, y: center.y)
        surface.move(Self.leftFinger, to: leftEnd, time: rehearsal.clock.time)
        surface.move(Self.rightFinger, to: rightEnd, time: rehearsal.clock.time)
        run(for: Self.frame)
        surface.end(Self.leftFinger, time: rehearsal.clock.time)
        surface.end(Self.rightFinger, time: rehearsal.clock.time)
        showFrame()
    }

    /// Returns the middle of a bar on the notes, counted from 1.
    func noteX(ofBar number: Int) -> Double {
        let bar: Range<Double> = song.practiceBars[number - 1].range.sixteenths
        return camera.x(of: (bar.lowerBound + bar.upperBound).half)
    }

    /// Returns the middle of a bar on the line of the song, counted from 1.
    func lineX(ofBar number: Int) -> Double {
        let bar: Range<Double> = song.practiceBars[number - 1].range.sixteenths
        return lineCamera.x(of: (bar.lowerBound + bar.upperBound).half)
    }

    /// Shows the next frame.
    private func showFrame() {
        let time: TimeInterval = rehearsal.clock.time
        let moment: StageMoment = model.follow(at: time)
        notes.follow(moment.scene, after: Self.frame, hasMotion: hasMotion)
        model.showed(
            StageReport(
                camera: camera,
                stick: notes.stickPlace,
                time: time,
                interval: Self.frame,
                isSounding: moment.isSounding
            )
        )
        line.session = model.shown
        line.follow(model.lineScene, after: Self.frame, hasMotion: hasMotion)
    }
}
