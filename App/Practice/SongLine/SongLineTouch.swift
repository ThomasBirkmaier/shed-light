import Foundation

/// A finger that came down on the line of the song and has not moved to the side yet.
struct SongLineTouch {
    /// How far a finger moves to the side until it moves the song, in points.
    private static let looseness: Double = 9
    /// How far it moves up or down until it means nothing any more, in points.
    private static let slip: Double = 24
    /// How long a finger may stay for a tap, in seconds.
    private static let longestTap: TimeInterval = 0.6

    /// The place where the finger came down.
    let start: CGPoint
    /// The index of the section that repeats, or stops doing so, when the finger leaves, or nothing if it leaves
    /// without a tap.
    private(set) var section: Int?
    /// How long the finger is there, in seconds.
    private var age: TimeInterval = 0

    /// Starts to follow a finger.
    ///
    /// - Parameters:
    ///   - start: The place where it came down.
    ///   - section: The index of the section at this place, or nothing if the finger does not tap one.
    init(at start: CGPoint, section: Int?) {
        self.start = start
        self.section = section
    }

    /// Lets time pass; a finger that stays for long does not tap.
    mutating func wait(for time: TimeInterval) {
        age += time
        if age > Self.longestTap {
            section = nil
        }
    }

    /// Follows the finger to a place and tells whether it moves the song from there on.
    mutating func moves(to point: CGPoint) -> Bool {
        if abs(point.y - start.y) > Self.slip {
            section = nil
        }
        return abs(point.x - start.x) >= Self.looseness
    }
}
