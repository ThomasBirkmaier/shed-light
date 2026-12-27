import CoreGraphics
import Foundation
import Testing

@testable import ShedLight

/// Checks how the controls come out of the camera island and go back.
@Suite("Camera island")
struct IslandTests {
    /// The size of the display of a large iPhone on its side in points.
    private static let display: CGSize = .init(width: 956, height: 440)

    /// Opens and closes the controls.
    private let island: IslandModel = .init()

    /// Lets some time pass.
    private func run(for duration: TimeInterval, isPlaying: Bool, isTouched: Bool) {
        let frame: TimeInterval = 1.0 / 120
        for _: Int in 0..<Int((duration / frame).rounded()) {
            island.follow(after: frame, isPlaying: isPlaying, isTouched: isTouched)
        }
    }

    /// Moves a finger away from the edge or back in steady steps and takes it away at once.
    private func pull(by way: Double, for duration: TimeInterval) {
        for step: Int in 0...10 {
            let share: Double = Double(step) / 10
            island.pull(to: way * share, at: duration * share)
        }
        island.release(at: duration)
    }

    /// Returns the places of the controls.
    private func geometry(
        isLeft: Bool,
        progress: CGFloat,
        hasIsland: Bool = true,
        isAway: Bool = false
    ) -> IslandGeometry {
        IslandGeometry(
            size: Self.display,
            isLeft: isLeft,
            hasIsland: hasIsland,
            isAway: isAway,
            progress: progress
        )
    }

    @Test("[SR-0b4618/AK-cqpx] stays as it was if the finger pulls the notes aside", arguments: [false, true])
    func sparesNotes(isOpen: Bool) {
        island.setOpen(isOpen)
        run(for: 1, isPlaying: false, isTouched: false)
        island.pull(to: 0, at: 0)
        island.pull(to: isOpen ? -9 : 9, at: 0.01)

        island.isLocked = true
        island.pull(to: 300, at: 0.2)
        island.release(at: 0.2)
        run(for: 1, isPlaying: false, isTouched: false)
        #expect(island.isOpen == isOpen)
        #expect(island.progress == (isOpen ? 1 : 0))

        island.isLocked = false
        pull(by: 0, for: 0.05)
        #expect(island.isOpen != isOpen)
    }

    @Test("[SR-0b4618/AK-r8wz] takes no second island along with the notes", arguments: [false, true])
    func leavesIsland(hasIsland: Bool) {
        let closed: IslandGeometry = geometry(isLeft: true, progress: 0, hasIsland: hasIsland, isAway: true)
        let open: IslandGeometry = geometry(isLeft: true, progress: 1, hasIsland: hasIsland, isAway: true)

        #expect(closed.shapeOpacity == 0)
        #expect(open.shapeOpacity == 1)
        #expect(geometry(isLeft: true, progress: 0, hasIsland: hasIsland).shapeOpacity == 1)
    }

    @Test(
        "[SR-35d4e7/AK-c5fy] knows an island by the room at the sides",
        arguments: [(0.0, false), (47.0, false), (59.0, true), (62.0, true)]
    )
    func knowsIsland(room: Double, hasIsland: Bool) {
        #expect(IslandGeometry.hasIsland(in: room) == hasIsland)
    }

    @Test("[SR-35d4e7/AK-t3jx] opens and closes with a tap")
    func taps() {
        pull(by: 0, for: 0.05)
        run(for: 1, isPlaying: false, isTouched: false)
        #expect(island.isOpen)
        #expect(island.progress == 1)

        pull(by: 2, for: 0.05)
        run(for: 1, isPlaying: false, isTouched: false)
        #expect(!island.isOpen)
        #expect(island.progress == 0)
    }

    @Test(
        "[SR-35d4e7/AK-g7kd] follows a slow finger and goes on where it leads",
        arguments: [(50.0, false), (60.0, true)]
    )
    func followsSlowFinger(way: Double, isOpen: Bool) {
        island.pull(to: 0, at: 0)
        island.pull(to: way, at: 1)
        #expect(abs(island.progress - way / 178) < 1e-9)

        island.release(at: 1.2)
        run(for: 1, isPlaying: false, isTouched: false)

        #expect(island.isOpen == isOpen)
    }

    @Test("[SR-35d4e7/AK-g7kd] opens and closes with a short quick swipe")
    func swipes() {
        pull(by: 30, for: 0.06)
        #expect(island.isOpen)
        run(for: 1, isPlaying: false, isTouched: false)

        pull(by: -30, for: 0.06)
        #expect(!island.isOpen)
    }

    @Test("[SR-35d4e7/AK-g7kd] gives way only a little beyond its end")
    func resists() {
        island.pull(to: 0, at: 0)
        island.pull(to: 600, at: 1)

        #expect(island.progress > 1)
        #expect(island.progress < 1.06)
    }

    @Test("[SR-35d4e7/AK-h2qe] closes three seconds after the last touch while the song plays")
    func closesWhilePlaying() {
        island.setOpen(true)
        run(for: 2.9, isPlaying: true, isTouched: false)
        #expect(island.isOpen)
        run(for: 5, isPlaying: true, isTouched: true)
        #expect(island.isOpen)
        run(for: 2.9, isPlaying: true, isTouched: false)
        #expect(island.isOpen)
        run(for: 0.2, isPlaying: true, isTouched: false)
        #expect(!island.isOpen)
    }

    @Test("[SR-35d4e7/AK-h2qe] stays while the song stands still or the settings for the click are open")
    func stays() {
        island.setOpen(true)
        run(for: 10, isPlaying: false, isTouched: false)
        #expect(island.isOpen)

        island.isNeeded = true
        run(for: 10, isPlaying: true, isTouched: false)
        #expect(island.isOpen)
    }

    @Test("[SR-35d4e7/AK-w9vb] shows itself for one and a half seconds at the first time")
    func greets() {
        island.greet()
        #expect(island.progress == 1)
        run(for: 1.4, isPlaying: false, isTouched: false)
        #expect(island.progress == 1)

        run(for: 1.2, isPlaying: false, isTouched: false)

        #expect(island.progress == 0)
    }

    @Test("[SR-35d4e7/AK-w9vb] stays at the first time if the drummer uses it at once")
    func staysAfterGreeting() {
        island.greet()
        run(for: 0.1, isPlaying: false, isTouched: true)
        run(for: 10, isPlaying: false, isTouched: false)

        #expect(island.isOpen)
    }

    @Test("[SR-35d4e7/AK-t3jx] opens and closes at once for a drummer who wants less motion")
    func skipsMotion() {
        island.hasMotion = false

        island.setOpen(true)
        #expect(island.progress == 1)
        island.setOpen(false)
        #expect(island.progress == 0)
    }

    @Test("[SR-35d4e7/AK-c5fy] grows from the island to a shape beside the notes", arguments: [false, true])
    func grows(isLeft: Bool) {
        let closed: IslandGeometry = geometry(isLeft: isLeft, progress: 0)
        let open: IslandGeometry = geometry(isLeft: isLeft, progress: 1)

        #expect(closed.shape == CGRect(x: isLeft ? 13 : 908, y: 159, width: 35, height: 122))
        #expect(open.shape == CGRect(x: isLeft ? 8 : 722, y: 8, width: 226, height: 424))
        #expect(closed.margin == 62)
        #expect(open.margin == 242)
        // Nothing to touch lies below the island.
        #expect(!open.content.intersects(closed.shape))
        #expect(open.shape.contains(open.content))
    }

    @Test("[SR-35d4e7/AK-c5fy] leads the tempo and the levels from beside the island into the shape")
    func leadsValues() {
        let number: CGSize = .init(width: 84, height: 60)
        let closed: IslandGeometry = geometry(isLeft: false, progress: 0)
        let open: IslandGeometry = geometry(isLeft: false, progress: 1)
        let small: CGPoint = closed.number(ofSize: number)

        #expect(abs(small.x + 84 * 0.44 / 2 - 925.5) < 1e-9)
        #expect(small.y + 60 * 0.44 < closed.shape.minY)
        #expect(open.number(ofSize: number) == CGPoint(x: open.content.minX, y: open.content.minY - 5))
        for index: Int in 0..<3 {
            #expect(closed.bar(index, of: 3).minY > closed.shape.maxY)
            let level: CGRect = open.level(index, of: 3)
            #expect(abs(open.bar(index, of: 3).midX - level.midX) < 1e-9)
            #expect(open.bar(index, of: 3).maxY < level.maxY)
        }
        #expect(!open.level(2, of: 3).intersects(open.button(below: 3).insetBy(dx: 0.01, dy: 0.01)))
        #expect(closed.contentOpacity == 0)
        #expect(open.contentOpacity == 1)
        #expect(open.unitOpacity == 0)
    }

    @Test("[SR-35d4e7/AK-c5fy] stays out of sight at rest on an iPhone without an island")
    func hidesWithoutIsland() {
        let closed: IslandGeometry = geometry(isLeft: true, progress: 0, hasIsland: false)
        let open: IslandGeometry = geometry(isLeft: true, progress: 1, hasIsland: false)

        #expect(closed.shape.maxX == 0)
        #expect(open.shape == geometry(isLeft: true, progress: 1).shape)
    }
}
