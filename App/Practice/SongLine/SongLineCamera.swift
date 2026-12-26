import Foundation

/// Decides which part of the song its line shows, and moves there.
///
/// Places are numbers of bars from the start of the song.
struct SongLineCamera {
    /// How long the line stays where the drummer moved it, in seconds.
    private static let lookTime: TimeInterval = 5

    /// How much of the song has room on the line.
    let layout: SongLineLayout
    /// Tells whether a finger holds an end of the loop, so that the line stands still under it.
    var isHeld: Bool = false
    /// The parts of the line at their present places.
    private(set) var motion: SongLineMotion

    /// The bars that repeat, or nothing if the whole song does.
    private var loop: Range<Double>?
    /// How many times wider than usual the drummer wants the bars.
    private var zoom: Double = 1
    /// How long the line still stays where the drummer moved it, in seconds.
    private var lookLeft: TimeInterval = 0

    /// The bars that the line shows.
    var visible: Range<Double> {
        let reach: Double = layout.width.half / motion.barWidth
        return motion.center - reach..<motion.center + reach
    }

    /// Shows the part of the song that plays.
    ///
    /// - Parameters:
    ///   - layout: How much of the song has room on the line.
    ///   - scene: What plays.
    init(layout: SongLineLayout, scene: SongLineScene) {
        self.layout = layout
        loop = scene.loop
        let barWidth: Double = layout.barWidth(around: scene.loop, zoom: 1)
        let center: Double = layout.center(around: scene.loop, place: scene.place, barWidth: barWidth)
        motion = SongLineMotion(at: .init(barWidth: barWidth, center: center, loop: scene.loop))
    }

    /// Moves everything on.
    ///
    /// - Parameters:
    ///   - scene: What plays now.
    ///   - time: The time since the last step in seconds, or nothing to go to the end of the way at once.
    mutating func follow(_ scene: SongLineScene, after time: TimeInterval?) {
        // The line does not wait to show another loop that the drummer chose somewhere else.
        lookLeft = scene.isScrubbed || scene.loop != loop ? 0 : max(0, lookLeft - (time ?? 0))
        loop = scene.loop
        var target: SongLineMotion.Target = .init(
            barWidth: motion.barWidth,
            center: motion.center,
            loop: scene.loop
        )
        if !isHeld, lookLeft == 0 {
            target.barWidth = layout.barWidth(around: scene.loop, zoom: zoom)
            target.center =
                scene.isAside
                ? layout.kept((scene.notes ?? visible).middle, barWidth: target.barWidth)
                : layout.center(around: scene.loop, place: scene.place, barWidth: target.barWidth)
        }
        if scene.isScrubbed {
            // The song moves with the finger, so nothing may lag behind.
            motion.center = target.center
        }
        if let time: TimeInterval {
            motion.approach(target, after: time)
        } else {
            motion = SongLineMotion(at: target)
        }
    }

    /// Shows another part of the song for a while.
    mutating func look(at center: Double) {
        motion.center = layout.kept(center, barWidth: motion.barWidth)
        lookLeft = Self.lookTime
    }

    /// Goes back to the part that plays.
    mutating func endLook() {
        lookLeft = 0
    }

    /// Shows a part of the song at once while a finger pulls an end of the loop.
    mutating func pull(to part: Range<Double>) {
        motion.barWidth = layout.width / part.length
        motion.center = part.middle
    }

    /// Shows the frame of a loop at once, because a finger already drew it.
    mutating func show(_ loop: Range<Double>) {
        motion.show(loop)
    }

    /// Makes the bars wider or narrower around a place on the line that stays where it is.
    ///
    /// - Parameters:
    ///   - barWidth: The width of a bar in points.
    ///   - x: The distance of the place from the left edge in points.
    mutating func setBarWidth(_ barWidth: Double, at x: Double) {
        let middle: Double = place(atX: x)
        zoom = layout.zoom(ofBarWidth: barWidth, around: loop)
        motion.barWidth = layout.barWidth(around: loop, zoom: zoom)
        look(at: middle - (x - layout.width.half) / motion.barWidth)
    }

    /// Returns the distance of a place from the left edge in points.
    func x(of place: Double) -> Double {
        layout.width.half + (place - motion.center) * motion.barWidth
    }

    /// Returns the distances of both ends of a part of the song from the left edge in points.
    func x(of part: Range<Double>) -> Range<Double> {
        x(of: part.lowerBound)..<x(of: part.upperBound)
    }

    /// Returns the place at a distance from the left edge in points.
    func place(atX x: Double) -> Double {
        motion.center + (x - layout.width.half) / motion.barWidth
    }
}
