import CoreFoundation
import Observation

/// Moves the page with the notes aside, so that the library comes out below it, and over the library again.
@Observable
final class NotesSlide {
    /// How far from the left edge a finger comes down at most, in points: there nothing of the notes has begun.
    static let reach: CGFloat = 20
    /// The speed in points per second from which the direction decides where the page goes.
    private static let swipeSpeed: CGFloat = 250
    /// The part of the width that a slow finger has to pull the page aside.
    private static let share: CGFloat = 0.5
    /// The shortest way in points on which the page keeps the speed of the finger, and its highest speed in ways per
    /// second.
    private static let shortestWay: CGFloat = 1
    private static let highestSpeed: CGFloat = 20

    /// How far a finger has pulled the page aside, in points.
    private(set) var distance: CGFloat = 0
    /// Tells whether a finger has pulled the page aside.
    private(set) var isPulled: Bool = false
    /// Tells whether the page goes to the left, because the library shows what comes after the notes, and not to the
    /// right, back to where the drummer opened the song.
    private(set) var isForward: Bool = false

    /// The speed with which the page goes on after the finger left it, in ways per second.
    @ObservationIgnored private(set) var speed: Double = 0

    /// Tells whether the finger on the display belongs to the page, so that no control below it follows it as well.
    @ObservationIgnored private(set) var hasFinger: Bool = false

    /// Tells whether a finger that comes down at a place can pull the page aside.
    ///
    /// - Parameters:
    ///   - point: The place on the display.
    ///   - size: The size of the display.
    ///   - isIslandLeft: Whether the camera island lies at the left edge of an iPhone on its side; a finger beside it
    ///     pulls the controls out of the island.
    /// - Returns: Whether the finger can pull.
    static func starts(at point: CGPoint, in size: CGSize, isIslandLeft: Bool) -> Bool {
        let isBesideIsland: Bool =
            size.width > size.height && isIslandLeft
            && IslandGeometry.isBesideIsland(point.y, height: size.height)
        return point.x <= reach && !isBesideIsland
    }

    /// Follows a finger.
    ///
    /// - Parameter way: The way of the finger away from the edge in points.
    func pull(to way: CGFloat) {
        hasFinger = true
        distance = max(0, way)
        if isPulled != (distance > 0) {
            isPulled.toggle()
        }
    }

    /// Leaves the next finger to the controls again.
    func forgetFinger() {
        hasFinger = false
    }

    /// Tells where the page goes after the finger left it, and keeps the speed for the way there.
    ///
    /// - Parameters:
    ///   - speed: The speed of the finger away from the edge in points per second.
    ///   - width: The width of the page in points.
    /// - Returns: Whether the page goes on to the side; else it comes back.
    func goesAside(at speed: CGFloat, width: CGFloat) -> Bool {
        let isGoing: Bool = abs(speed) > Self.swipeSpeed ? speed > 0 : distance > width * Self.share
        let way: CGFloat = isGoing ? width - distance : -distance
        self.speed = abs(way) < Self.shortestWay ? 0 : min(max(speed / way, 0), Self.highestSpeed)
        return isGoing
    }

    /// Follows the library when it opens or closes.
    ///
    /// - Parameters:
    ///   - isOpen: Whether the library is open.
    ///   - isAhead: Whether it shows what comes after the notes.
    func follow(library isOpen: Bool, isAhead: Bool) {
        if !isOpen || !isPulled {
            // No finger moves the page, so it starts from rest.
            speed = 0
        }
        if isOpen {
            isForward = isAhead
        }
    }
}
