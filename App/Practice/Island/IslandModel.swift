import Foundation
import Observation

/// Opens and closes the shape with the tempo and the levels that lives in the camera island.
@Observable
final class IslandModel {
    /// How long the shape stays after the last touch while the song plays, in seconds.
    private static let stay: TimeInterval = 3
    /// How long the shape stays when the drummer sees it for the first time, in seconds.
    private static let greetingTime: TimeInterval = 1.5

    /// How far the shape is open: from 0 for the island to 1, and a little more on a swing.
    private(set) var progress: Double = 0
    /// Tells whether the shape is open or on its way there.
    private(set) var isOpen: Bool = false

    /// Tells whether the island lies at the left edge of the screen.
    var isLeft: Bool = false

    /// Tells whether something else needs the shape, such as the settings for the click beside it.
    @ObservationIgnored var isNeeded: Bool = false
    /// Tells whether the shape moves instead of appearing at its place.
    @ObservationIgnored var hasMotion: Bool = true

    /// Tells whether the finger beside the island does something else; then the shape goes back to where it was.
    @ObservationIgnored var isLocked: Bool = false {
        didSet {
            if isLocked, finger != nil {
                finger = nil
                setOpen(isOpen)
            }
        }
    }

    /// Moves the shape.
    @ObservationIgnored private var spring: IslandSpring = .init()
    /// The finger that moves the shape, or nothing if none does.
    @ObservationIgnored private var finger: IslandFinger?
    /// How long the shape still stays, in seconds.
    @ObservationIgnored private var timeLeft: TimeInterval = 0
    /// Tells whether the shape only shows where it lives.
    @ObservationIgnored private var isGreeting: Bool = false

    /// Opens or closes the shape.
    func setOpen(_ isOpen: Bool) {
        if self.isOpen != isOpen {
            self.isOpen = isOpen
        }
        isGreeting = false
        timeLeft = Self.stay
        spring.goal = isOpen ? 1 : 0
        if !hasMotion {
            spring.stand(at: spring.goal)
        }
        show()
    }

    /// Shows the open shape for a moment, so that the drummer knows where it lives.
    func greet() {
        setOpen(true)
        spring.stand(at: 1)
        show()
        isGreeting = true
        timeLeft = Self.greetingTime
    }

    /// Moves on to the next frame.
    ///
    /// - Parameters:
    ///   - time: The time since the last frame in seconds.
    ///   - isPlaying: Whether the song plays; else the shape stays, because nobody reads the notes.
    ///   - isTouched: Whether a finger changes something in the shape, or did so just now.
    func follow(after time: TimeInterval, isPlaying: Bool, isTouched: Bool) {
        guard finger == nil else {
            return
        }
        if isTouched || isNeeded {
            isGreeting = false
            timeLeft = Self.stay
        } else if isOpen, isPlaying || isGreeting {
            timeLeft -= time
            if timeLeft <= 0 {
                setOpen(false)
            }
        }
        if !spring.isAtRest {
            spring.advance(by: time)
            show()
        }
    }

    /// Follows a finger that pulls the shape out of the island or pushes it back.
    ///
    /// - Parameters:
    ///   - distance: The way of the finger away from the edge since it came down, in points.
    ///   - time: The time at which it is there.
    func pull(to distance: Double, at time: TimeInterval) {
        guard !isLocked else {
            return
        }
        var pulling: IslandFinger = finger ?? IslandFinger(from: spring.place, isOpen: isOpen, time: time)
        pulling.move(to: distance, at: time)
        finger = pulling
        isGreeting = false
        if let place: Double = pulling.place {
            spring.stand(at: place)
            show()
        }
    }

    /// Lets the shape go on by itself after the finger left it; a tap opens or closes it.
    func release(at time: TimeInterval) {
        guard let end: (isOpen: Bool, speed: Double) = finger?.end(at: time) else {
            return
        }
        finger = nil
        spring.speed = end.speed
        setOpen(end.isOpen)
    }

    /// Shows the present place of the shape.
    private func show() {
        if progress != spring.place {
            progress = spring.place
        }
    }
}
