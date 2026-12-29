import Foundation

/// Decides which part of the song its line shows, and moves there.
///
/// In the whole song, the line flows below the stick, as the notes above do. All times in the song are sixteenth notes
/// from its start.
struct SongLineCamera {
    /// How long the line stays where the drummer moved it, in seconds.
    private static let lookTime: TimeInterval = 5
    /// How far the song goes on at most between two frames; everything longer is a jump to another place.
    private static let longestStep: Double = 2

    /// How much of the song has room on the line.
    private(set) var layout: SongLineLayout
    /// The parts of the line at their present places.
    private(set) var motion: SongLineMotion
    /// The distance of the left edge of the line from that of the screen in points.
    var left: Double

    /// What played in the last frame.
    private var scene: SongLineScene
    /// How long the line still stays where the drummer moved it, in seconds.
    private var lookLeft: TimeInterval = 0

    /// The part of the song that the line shows.
    var visible: Range<Double> { motion.start..<motion.start + layout.length }

    /// The distance of the stick from the left edge of the line while the song flows below it, in points.
    private var stick: Double { scene.stick - left }

    /// The time at the left edge of the line that belongs to what plays.
    private var goal: Double {
        let start: Double = layout.start(around: scene.loop, place: scene.place, stick: stick)
        guard scene.isAside, let notes: Range<Double> = scene.notes else {
            return start
        }
        return layout.start(near: start, showing: notes)
    }

    /// Shows the part of the song that plays.
    ///
    /// - Parameters:
    ///   - layout: How much of the song has room on the line.
    ///   - scene: What plays.
    ///   - left: The distance of the left edge of the line from that of the screen in points.
    init(layout: SongLineLayout, scene: SongLineScene, left: Double) {
        self.layout = layout
        self.scene = scene
        self.left = left
        motion = SongLineMotion(at: 0, loop: scene.loop)
        motion.move(to: goal)
    }

    /// Moves everything on.
    ///
    /// - Parameters:
    ///   - new: What plays now.
    ///   - time: The time since the last step in seconds.
    ///   - hasMotion: Whether everything glides to a new place instead of going there at once.
    mutating func follow(_ new: SongLineScene, after time: TimeInterval, hasMotion: Bool) {
        let old: SongLineScene = scene
        let wasLooking: Bool = lookLeft > 0
        scene = new
        // The line does not wait to show another loop that the drummer chose somewhere else.
        lookLeft = new.isScrubbed || new.loop != old.loop ? 0 : max(0, lookLeft - time)
        if lookLeft == 0 {
            // The next round of a loop starts at once, as in the music.
            let isNextRound: Bool = new.loop != nil && new.place < old.place
            let isJump: Bool =
                !new.isScrubbed && !isNextRound && abs(new.place - old.place) > Self.longestStep
            if wasLooking || isJump || new.loop != old.loop || new.isAside != old.isAside {
                motion.glide(to: goal)
            } else {
                motion.move(to: goal)
            }
        }
        if hasMotion {
            motion.settle(loop: new.loop, scale: layout.scale, after: lookLeft == 0 ? time : 0)
        } else {
            motion = SongLineMotion(at: lookLeft == 0 ? goal : motion.start, loop: new.loop)
        }
    }

    /// Takes a line of another width while the controls beside it come or go; everything goes to its place at once.
    mutating func setLayout(_ layout: SongLineLayout) {
        self.layout = layout
        let start: Double = lookLeft == 0 ? goal : layout.kept(motion.start, stick: stick)
        motion = SongLineMotion(at: start, loop: scene.loop)
    }

    /// Shows another part of the song for a while.
    ///
    /// - Parameter time: How far to go forward, or back if it is negative.
    mutating func look(by time: Double) {
        motion = SongLineMotion(at: layout.kept(motion.start + time, stick: stick), loop: scene.loop)
        lookLeft = Self.lookTime
    }

    /// Returns the distance of a time from the left edge in points.
    func x(of time: Double) -> Double {
        (time - motion.start) * layout.scale
    }

    /// Returns the distances of both ends of a part of the song from the left edge in points.
    func x(of part: Range<Double>) -> Range<Double> {
        x(of: part.lowerBound)..<x(of: part.upperBound)
    }

    /// Returns the time at a distance from the left edge in points.
    func place(atX x: Double) -> Double {
        motion.start + x / layout.scale
    }
}
