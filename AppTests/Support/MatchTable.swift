import CoreGraphics
import Foundation
import PracticeCore

@testable import ShedLight

/// The picture of a recording and its notes without a display, so that a finger can move it in a test.
final class MatchTable {
    /// The name of the finger.
    private static let finger: Int = 1
    /// The time between two frames in seconds.
    private static let frame: TimeInterval = 0.01
    /// The number of steps in which a finger goes its way.
    private static let stepCount: Int = 20

    /// The size of the picture in points, and the heights of its two halves in which a finger comes down.
    private static let width: Double = 400
    private static let height: Double = 264
    private static let soundHeight: Double = 60
    private static let notesHeight: Double = 200
    /// The way in points after which a finger has told its direction.
    private static let firstWay: Double = 10

    /// A place on the recording and one on the notes.
    static let onSound: CGPoint = .init(x: width.half, y: soundHeight)
    static let onNotes: CGPoint = .init(x: width.half, y: notesHeight)

    /// The song with its player.
    let rehearsal: Rehearsal = .init()
    /// What the page shows.
    let match: MatchModel
    /// The picture.
    let surface: MatchSurface = .init()

    /// The state of practicing.
    var session: PracticeSession { rehearsal.model.session }
    /// The second of the recording that the drummer sees at the stick.
    var second: Double { surface.camera.scene.place + surface.camera.scene.offset }

    /// Opens the page of the song that comes with the app on an upright iPhone.
    init() {
        match = MatchModel(rehearsal.model)
        surface.send = { [match] gesture in match.handle(gesture) }
        surface.song = rehearsal.model.session.song
        surface.camera.size = CGSize(width: Self.width, height: Self.height)
        run(for: Self.frame)
    }

    /// Lets time pass while the picture follows the song.
    func run(for duration: TimeInterval) {
        let end: TimeInterval = rehearsal.clock.time + duration
        while rehearsal.clock.time < end {
            rehearsal.clock.time += Self.frame
            surface.camera.scene = match.follow(at: rehearsal.clock.time)
        }
    }

    /// Puts a finger down and moves it, a frame for each step.
    ///
    /// The first step only tells the direction, as with a real finger, so the way counts from there.
    func press(at start: CGPoint, by way: CGSize) {
        surface.begin(Self.finger, at: start, time: rehearsal.clock.time)
        let length: Double = hypot(way.width, way.height)
        let first: CGPoint = .init(
            x: start.x + way.width / length * Self.firstWay,
            y: start.y + way.height / length * Self.firstWay
        )
        surface.move(Self.finger, to: first, time: rehearsal.clock.time)
        for step: Int in 1...Self.stepCount {
            run(for: Self.frame)
            let share: Double = Double(step) / Double(Self.stepCount)
            surface.move(
                Self.finger,
                to: CGPoint(x: first.x + way.width * share, y: first.y + way.height * share),
                time: rehearsal.clock.time
            )
        }
        run(for: Self.frame)
    }

    /// Takes the finger away.
    func lift() {
        surface.end(Self.finger, time: rehearsal.clock.time)
        run(for: Self.frame)
    }

    /// Moves a finger and takes it away.
    func drag(from start: CGPoint, by way: CGSize) {
        press(at: start, by: way)
        lift()
    }
}
