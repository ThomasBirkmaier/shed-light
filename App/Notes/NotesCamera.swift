import Foundation
import Notation

/// Decides which part of a song the stage shows, and moves there.
///
/// The notes are one continuous surface: the stage shows any place in any width. All times in the song are sixteenth
/// notes from its start.
struct NotesCamera {
    /// A way from one part of the song to another.
    private struct Glide {
        /// The part from which the way starts.
        let start: Range<Double>
        /// The time since then in seconds.
        var elapsed: TimeInterval = 0
    }

    /// A change of the size of the notes by the fingers of the drummer.
    private struct Resizing {
        /// The part of the song that the stage showed before.
        let oldWindow: Range<Double>
        /// How many times larger than usual the drummer wanted the notes of the whole song before.
        let oldZoom: Double
        /// The part of the song that the stage would show if the song had no ends.
        ///
        /// It makes the way back lead exactly to where the change started.
        var part: Range<Double>
        /// The start of what the stage shows of this part.
        var shownStart: Double
    }

    /// How long the stage needs to another part of the song, in seconds.
    private static let glideTime: TimeInterval = 0.32
    /// How far another part may lie away so that the stage still glides there, compared to the length of both parts.
    private static let longestGlide: Double = 6
    /// How much smaller than usual the notes of a loop may be so that they stay as they are after the loop.
    private static let readableShare: Double = 1.6
    /// The share of its length up to which a loop counts as shown in part.
    private static let partShare: Double = 0.97
    /// The place in the view behind which the stick never runs while a finger moves the song.
    private static let lastShare: Double = 0.97
    /// The smallest size of the notes with which a song opens.
    private static let leastOpeningZoom: Double = 0.4
    /// How much larger or smaller than usual the drummer can make the notes of the song.
    private static let zooms: ClosedRange<Double> = 0.001...3
    /// The share of the song from which the stage shows all of it, because the drummer wanted nearly all.
    private static let wholeShare: Double = 0.85
    /// The difference below which two times are the same.
    private static let tolerance: Double = 0.01

    /// Knows what the stage has room for.
    private(set) var view: StageView
    /// The part of the song that the stage shows now.
    private(set) var window: Range<Double>
    /// How many times larger than usual the drummer wants the notes of the whole song.
    private(set) var zoom: Double
    /// Tells whether a finger holds the notes, so that they do not move on their own.
    var isHeld: Bool = false

    /// The part of the song to which the stage moves.
    private var target: Range<Double>
    /// The way to that part, or nothing if the stage is there.
    private var glide: Glide?
    /// What played in the last frame.
    private var scene: Scene
    /// The loop to which the view belongs, or nothing if it belongs to the whole song.
    private var fittedLoop: Range<Double>?
    /// Tells whether the drummer chose the view.
    private var isMoved: Bool = false
    /// Tells whether the view shrank for a loop that a finger still changes.
    private var isPulled: Bool = false
    /// Tells whether the whole song has the size of the loop before it until the view moves on.
    private var isLoopSized: Bool = false
    /// The change of the size of the notes that goes on, or nothing without one.
    private var resizing: Resizing?
    /// Tells whether the view goes with the time that plays.
    private var isFollowing: Bool = true

    /// The width of a sixteenth note in points.
    var scale: Double { view.room / window.length }

    /// The part of the song to which the stage moves; it shows this part when nothing moves.
    var restingWindow: Range<Double> { target }

    /// Tells whether the drummer moved the view away from the loop or made its notes larger.
    var isAside: Bool { isMoved && scene.loop != nil }

    /// Tells whether the whole song is in view.
    var showsWholeSong: Bool { window.length > view.end - Self.tolerance }

    /// Shows the part of the song that plays.
    ///
    /// - Parameters:
    ///   - view: Knows what the stage has room for.
    ///   - scene: What plays.
    ///   - zoom: How many times larger than usual the drummer wanted the notes of the whole song the last time.
    init(view: StageView, scene: Scene, zoom: Double) {
        self.view = view
        self.scene = scene
        self.zoom = zoom < Self.leastOpeningZoom ? 1 : zoom.clamped(to: Self.zooms)
        fittedLoop = scene.loop
        target =
            scene.loop.map(view.window)
            ?? view.page(at: scene.position, length: view.length(zoom: self.zoom))
        window = target
    }

    /// Moves on to the next frame.
    ///
    /// - Parameters:
    ///   - new: What plays now.
    ///   - time: The time since the last frame in seconds, or nothing to go to another part of the song at once.
    mutating func follow(_ new: Scene, after time: TimeInterval?) {
        let old: Scene = scene
        scene = new
        if new.isScrubbed {
            scrub(by: new.position - old.position)
        } else if !isHeld {
            if new.loop != fittedLoop || isPulled {
                fitLoop()
            } else if new.startCount != old.startCount {
                fitAtStart()
            } else {
                turn()
            }
        } else if new.loop != nil {
            isFollowing = target.contains(new.position)
        }
        advance(after: time)
    }

    /// Takes the measures of another stage.
    mutating func setView(_ view: StageView) {
        self.view = view
        guard let loop: Range<Double> = scene.loop else {
            let length: Double = view.length(zoom: zoom)
            let same: Range<Double> = view.kept(target.lowerBound..<target.lowerBound + length)
            show(same.contains(scene.position) ? same : view.page(at: scene.position, length: length))
            return
        }
        show(isMoved ? view.kept(target) : view.window(around: loop))
    }

    /// Looks at another part of the song without a change of what plays.
    ///
    /// - Parameter time: How far to go forward, or back if it is negative.
    mutating func look(by time: Double) {
        show(view.kept(window.lowerBound + time..<window.upperBound + time))
        isMoved = true
        isFollowing = scene.loop == nil || window.contains(scene.position)
    }

    /// Prepares for a change of the size of the notes.
    mutating func startZoom() {
        resizing = Resizing(oldWindow: window, oldZoom: zoom, part: window, shownStart: window.lowerBound)
    }

    /// Makes the notes larger or smaller.
    ///
    /// The time that plays keeps its place on the stage. While a loop rests, or if that time is out of view, the place
    /// under the finger does.
    ///
    /// - Parameters:
    ///   - factor: How many times larger the notes get.
    ///   - x: The distance of the finger from the left edge of the stage in points.
    mutating func zoom(by factor: Double, at x: Double) {
        let isAtStick: Bool = window.contains(scene.position) && (scene.loop == nil || scene.isPlaying)
        // If the music moved the notes meanwhile, the change goes on from there.
        let part: Range<Double> =
            resizing.flatMap { change in change.shownStart == window.lowerBound ? change.part : nil }
            ?? window
        let share: Double =
            isAtStick
            ? (scene.position - part.lowerBound) / part.length
            : ((x - view.margin) / view.room).clamped(to: 0...1)
        let length: Double = (part.length / factor).clamped(to: view.lengths)
        let start: Double = part.lowerBound + share * (part.length - length)
        show(view.kept(start..<start + length))
        resizing?.part = start..<start + length
        resizing?.shownStart = window.lowerBound
        isMoved = true
        isLoopSized = false
        if scene.loop == nil {
            zoom = view.zoom(ofLength: length).clamped(to: Self.zooms)
        } else {
            isFollowing = window.contains(scene.position)
        }
    }

    /// Ends a change of the size.
    ///
    /// Nearly the whole song becomes the whole song, and a loop that plays and has room comes into view as a whole.
    mutating func endZoom() {
        resizing = nil
        if window.length > view.end * Self.wholeShare {
            go(to: 0..<view.end, isJump: false)
            if scene.loop == nil {
                zoom = view.zoom(ofLength: view.end).clamped(to: Self.zooms)
            }
            return
        }
        guard let loop: Range<Double> = scene.loop, scene.isPlaying, window.overlaps(loop) else {
            return
        }
        if window.length >= loop.length {
            let first: Double = max(0, loop.upperBound - window.length)
            let last: Double = max(first, min(loop.lowerBound, view.end - window.length))
            let start: Double = window.lowerBound.clamped(to: first...last)
            go(to: start..<start + window.length, isJump: false)
        }
    }

    /// Takes back a change of the size, because the finger turned out to do something else.
    mutating func undoZoom() {
        if let resizing: Resizing {
            show(resizing.oldWindow)
            zoom = resizing.oldZoom
        }
        resizing = nil
    }

    /// Shows a part of the song for as long as a finger changes the loop.
    mutating func pull(to window: Range<Double>) {
        show(window)
        isPulled = true
    }

    /// Returns the distance of a time from the left edge of the stage in points.
    func x(of position: Double) -> Double {
        view.margin + (position - window.lowerBound) * scale
    }

    /// Returns the distances of both ends of a part of the song from the left edge of the stage in points.
    func x(of part: Range<Double>) -> Range<Double> {
        x(of: part.lowerBound)..<x(of: part.upperBound)
    }

    /// Returns the time at a distance from the left edge of the stage in points.
    func position(atX x: Double) -> Double {
        window.lowerBound + (x - view.margin) / scale
    }

    /// Moves the notes below the stick, which keeps its place on the stage.
    ///
    /// At the ends of the song the notes stand, and the stick moves.
    private mutating func scrub(by time: Double) {
        let length: Double = window.length
        let last: Double = max(0, view.end - length)
        var start: Double = min((window.lowerBound + time).clamped(to: 0...last), scene.position)
        start = min(max(start, scene.position - length * Self.lastShare), last)
        show(start..<start + length)
        isMoved = true
    }

    /// Shows a loop that the drummer just chose, or the song after a loop.
    private mutating func fitLoop() {
        fittedLoop = scene.loop
        isPulled = false
        isLoopSized = false
        if let loop: Range<Double> = scene.loop {
            isMoved = false
            isFollowing = true
            if zoom < Self.leastOpeningZoom {
                // After a look at the whole song, the notes have a size again that a drummer can read.
                zoom = 1
            }
            go(to: view.window(around: loop), isJump: false)
            return
        }
        let isReadable: Bool = isMoved || view.zoom(ofLength: target.length) * Self.readableShare > zoom
        isFollowing = true
        isMoved = isReadable && target.contains(scene.position)
        isLoopSized = isMoved
        if !isMoved {
            go(to: view.page(at: scene.position, length: view.length(zoom: zoom)), isJump: false)
        }
    }

    /// Shows the loop as a whole again if the drummer looked beyond it before the start.
    ///
    /// Notes that the drummer made larger stay so.
    private mutating func fitAtStart() {
        guard isMoved, let loop: Range<Double> = scene.loop else {
            return
        }
        isFollowing = true
        let isInside: Bool =
            target.lowerBound >= loop.lowerBound - view.usualBar
            && target.upperBound <= loop.upperBound + view.usualBar
        guard isInside, target.length < loop.length * Self.partShare else {
            isMoved = false
            go(to: view.window(around: loop), isJump: false)
            return
        }
        if !target.contains(scene.position) {
            go(to: view.page(at: scene.position, length: target.length), isJump: true)
        }
    }

    /// Moves on when the stick reaches the end of what the stage shows.
    private mutating func turn() {
        let position: Double = scene.position
        let isInView: Bool = target.contains(position)
        isFollowing = isFollowing || isInView
        let end: Double = scene.loop?.upperBound ?? view.end
        let turn: Double? = view.turn(from: target, until: end)
        let isDue: Bool =
            scene.isPlaying
            ? isFollowing && (position < target.lowerBound || turn.map { turn in position >= turn } == true)
            : scene.loop == nil && !isInView
        if isDue {
            let isBack: Bool = position < target.lowerBound
            let length: Double = isLoopSized ? view.length(zoom: zoom) : target.length
            isLoopSized = false
            go(to: view.page(at: position, length: length), isJump: isBack)
        }
        isFollowing = scene.loop == nil || target.contains(position)
    }

    /// Goes to another part of the song.
    ///
    /// - Parameters:
    ///   - part: The part.
    ///   - isJump: Whether the stage shows the part at once, because the music jumps there too.
    private mutating func go(to part: Range<Double>, isJump: Bool) {
        guard part != target else {
            return
        }
        let way: Double = abs(part.lowerBound - window.lowerBound)
        let isNear: Bool = way < Self.longestGlide * (part.length + window.length)
        target = part
        glide = isJump || !isNear ? nil : Glide(start: window)
        if glide == nil {
            window = part
        }
    }

    /// Shows a part of the song at once.
    private mutating func show(_ part: Range<Double>) {
        target = part
        window = part
        glide = nil
    }

    /// Goes on with the way to another part of the song.
    private mutating func advance(after time: TimeInterval?) {
        guard var glide: Glide else {
            return
        }
        glide.elapsed += time ?? Self.glideTime
        let left: Double = max(0, 1 - glide.elapsed / Self.glideTime)
        // The way ends slowly.
        let rest: Double = left * left * left
        let start: Double = target.lowerBound + (glide.start.lowerBound - target.lowerBound) * rest
        let end: Double = target.upperBound + (glide.start.upperBound - target.upperBound) * rest
        window = rest > 0 ? start..<end : target
        self.glide = rest > 0 ? glide : nil
    }
}
