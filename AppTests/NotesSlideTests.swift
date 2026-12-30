import CoreGraphics
import Testing

@testable import ShedLight

/// Checks how a finger pulls the notes aside, so that the library comes out.
@Suite("Way back to the library")
struct NotesSlideTests {
    /// The size of the display of a large iPhone, upright and on its side, in points.
    private static let upright: CGSize = .init(width: 440, height: 956)
    private static let onItsSide: CGSize = .init(width: 956, height: 440)

    /// Moves the notes.
    private let slide: NotesSlide = .init()

    /// Pulls the notes aside and lets go of them; tells whether they go on.
    private func swipe(by way: CGFloat, at speed: CGFloat) -> Bool {
        slide.pull(to: way)
        return slide.goesAside(at: speed, width: Self.upright.width)
    }

    @Test(
        "[SR-0b4618/AK-wq7f] starts at the left edge",
        arguments: [(5.0, true), (20, true), (30, false), (435, false)]
    )
    func startsAtEdge(distance: CGFloat, canPull: Bool) {
        for size: CGSize in [Self.upright, Self.onItsSide] {
            for share: CGFloat in [0.02, 0.2, 0.8, 0.98] {
                let point: CGPoint = .init(x: distance, y: size.height * share)
                #expect(NotesSlide.starts(at: point, in: size, isIslandLeft: true) == canPull)
                #expect(NotesSlide.starts(at: point, in: size, isIslandLeft: false) == canPull)
            }
        }
    }

    @Test(
        "[SR-0b4618/AK-vq5z] leaves a finger beside the camera island to the controls",
        arguments: [150.0, 220, 290]
    )
    func sparesIsland(place: CGFloat) {
        let point: CGPoint = .init(x: 5, y: place)
        #expect(!NotesSlide.starts(at: point, in: Self.onItsSide, isIslandLeft: true))
        #expect(NotesSlide.starts(at: point, in: Self.onItsSide, isIslandLeft: false))
        #expect(NotesSlide.starts(at: point, in: Self.upright, isIslandLeft: true))
    }

    @Test(
        "[SR-0b4618/AK-jjb8] goes where the finger leads",
        arguments: [
            (60.0, 900.0, true), (300, -900, false), (120, 100, false), (260, 100, true), (260, -100, true)
        ]
    )
    func followsFinger(way: CGFloat, speed: CGFloat, goesAside: Bool) {
        #expect(swipe(by: way, at: speed) == goesAside)
        #expect(slide.isPulled)

        slide.pull(to: 0)
        #expect(!slide.isPulled)
    }

    @Test("follows the finger only to the right")
    func staysAtEdge() {
        slide.pull(to: -30)

        #expect(slide.distance == 0)
        #expect(!slide.isPulled)
    }

    @Test("[SR-0b4618/AK-jjb8] goes on as fast as the finger, and starts from rest when it comes back")
    func keepsSpeed() {
        #expect(swipe(by: 240, at: 600))
        #expect(slide.speed == 3)
        slide.follow(library: true, isAhead: false)
        #expect(slide.speed == 3)

        slide.follow(library: false, isAhead: false)
        #expect(slide.speed == 0)

        #expect(!swipe(by: 100, at: -500))
        #expect(slide.speed == 5)
        #expect(!swipe(by: 100, at: 200))
        #expect(slide.speed == 0)
        #expect(swipe(by: 439.5, at: 600))
        #expect(slide.speed == 0)
    }

    @Test("starts from rest when a button opens the library after a swipe back")
    func forgetsSpeed() {
        #expect(!swipe(by: 100, at: -500))
        slide.pull(to: 0)
        slide.follow(library: true, isAhead: false)

        #expect(slide.speed == 0)
    }

    @Test("[SR-0b4618/AK-nqqz] tells the page before the notes from the one after them")
    func tellsDirection() {
        slide.follow(library: true, isAhead: true)
        #expect(slide.isForward)
        slide.follow(library: false, isAhead: false)
        #expect(slide.isForward)

        // Files from another app open the library anew, and its list comes before the notes.
        slide.follow(library: true, isAhead: true)
        slide.follow(library: true, isAhead: false)
        #expect(!slide.isForward)
    }
}
