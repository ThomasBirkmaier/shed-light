import Foundation
import Notation

/// Decides which part of a song the stage shows, and moves there.
///
/// The notes are one continuous surface: the stage shows any place in any width. In the whole song, they flow below a
/// stick that keeps its place. Only bars that the drummer marked change the size of the notes, so that all of them are
/// in view; then they stand still, and the stick moves. A section does so too if it has room at the size that the
/// drummer chose, and else it flows. All times in the song are sixteenth notes from its start.
struct NotesCamera {
    /// How far another part may lie away so that the stage still glides there, compared to the length of both parts.
    private static let longestGlide: Double = 6
    /// How far the notes move at most between two frames of music that goes on, in sixteenth notes.
    ///
    /// Everything longer is a jump to another place.
    private static let longestStep: Double = 2
    /// The share of the song from which the stage shows all of it, because the drummer wanted nearly all.
    private static let wholeShare: Double = 0.85
    /// The difference below which two times are the same.
    private static let tolerance: Double = 0.01

    /// Knows what the stage has room for.
    private(set) var view: StageView
    /// The part of the song that the stage shows now.
    private(set) var window: Range<Double>
    /// How many times larger than usual the drummer wants the notes, except for bars that are marked.
    private(set) var zoom: Double
    /// Tells whether a finger marks bars or looks at another part of a loop, so that the notes do not move alone.
    var isHeld: Bool = false

    /// The part of the song to which the stage moves.
    private var target: Range<Double>
    /// The way to that part, or nothing if the stage is there.
    private var glide: Glide?
    /// What played in the last frame.
    private var scene: Scene
    /// The loop to which the view belongs, or nothing if it belongs to the whole song.
    private var fittedLoop: Range<Double>?
    /// Tells whether this loop is a section.
    private var isSectionFitted: Bool
    /// Tells whether the notes flow below the stick, because the whole song plays or a section that has no room.
    private var isFlowing: Bool
    /// Tells whether the drummer chose the view.
    private var isMoved: Bool = false
    /// The part of the song from before the view shrank for a loop that a finger still changes, or nothing without one.
    private var unpulledWindow: Range<Double>?
    /// The change of the size of the notes that goes on, or nothing without one.
    private var resizing: Resizing?
    /// Tells whether the view goes with the stick while the loop is not in view as a whole.
    private var isFollowing: Bool = true

    /// The width of a sixteenth note in points.
    var scale: Double { view.room / window.length }

    /// The part of the song to which the stage moves; it shows this part when nothing moves.
    var restingWindow: Range<Double> { target }

    /// Tells whether the drummer moved the view away from the loop or made its notes larger.
    var isAside: Bool { isMoved && scene.loop != nil }

    /// The place of the stick while the notes flow below it, as a share of the room for the notes: fingers that change
    /// the size of the notes keep it where it was.
    private var stickShare: Double { resizing?.share ?? StageView.stickShare }

    /// Tells whether the notes stand while the stick moves: a loop does as long as all of it is in view, and as long as
    /// it rests or fingers change its size.
    private var standsStill: Bool {
        guard let loop: Range<Double> = scene.loop else {
            return false
        }
        guard resizing == nil else {
            return !isFlowing || !isFollowing
        }
        let isWhole: Bool = target.lowerBound <= loop.lowerBound && target.upperBound >= loop.upperBound
        return isWhole || !isFlowing && !scene.isPlaying
    }

    /// Tells whether the notes have a size of their own, because bars that the drummer marked repeat.
    private var hasOwnSize: Bool { scene.loop != nil && !scene.isSection }

    /// Tells whether the whole song is in view.
    var showsWholeSong: Bool { window.length > view.end - Self.tolerance }

    /// Shows the part of the song that plays.
    ///
    /// - Parameters:
    ///   - view: Knows what the stage has room for.
    ///   - scene: What plays.
    ///   - zoom: How many times larger than usual the drummer wanted the notes the last time.
    init(view: StageView, scene: Scene, zoom: Double) {
        self.view = view
        self.scene = scene
        self.zoom = zoom
        fittedLoop = scene.loop
        isSectionFitted = scene.isSection
        isFlowing = true
        target = 0..<view.end
        window = target
        show(usualPart())
    }

    /// Moves on to the next frame.
    ///
    /// - Parameters:
    ///   - new: What plays now.
    ///   - time: The time since the last frame in seconds, or nothing to go to another part of the song at once.
    mutating func follow(_ new: Scene, after time: TimeInterval?) {
        let old: Scene = scene
        scene = new
        if !isHeld {
            if new.loop != fittedLoop || new.isSection != isSectionFitted || unpulledWindow != nil {
                fitLoop()
            } else if new.startCount != old.startCount, isMoved {
                fitAtStart()
            }
            flow(from: old.position)
        } else if resizing != nil, isFlowing, isFollowing {
            // Notes that flow go on below the stick while a finger changes their size.
            flow(from: old.position)
        }
        advance(after: time)
    }

    /// Takes the measures of another stage.
    mutating func setView(_ view: StageView) {
        let isWhole: Bool = showsWholeSong && !hasOwnSize
        self.view = view
        if isWhole {
            zoom = view.zoom(ofLength: view.end)
        }
        show(isMoved ? view.kept(target, after: target) : usualPart())
    }

    /// Takes a stage of another width while the controls beside it come or go.
    ///
    /// Bars that the drummer marked and the whole song stay in view as a whole. Else the notes keep their size, and
    /// only the number of bars changes.
    mutating func setWidth(_ view: StageView) {
        let isWhole: Bool = showsWholeSong
        var length: Double = isWhole ? view.end : target.length * view.room / self.view.room
        self.view = view
        if isWhole, !hasOwnSize {
            zoom = view.zoom(ofLength: view.end)
        } else if !hasOwnSize {
            // A stage that got too narrow for the size must not change what the drummer chose.
            length = view.length(zoom: zoom)
        }
        let wasFlowing: Bool = isFlowing
        let part: Range<Double> =
            isMoved
            ? view.kept(target.lowerBound..<target.lowerBound + length, after: target)
            : usualPart(length: length.clamped(to: view.lengths))
        if isFlowing == wasFlowing {
            move(to: part)
        } else {
            go(to: part, isJump: false)
        }
    }

    /// Looks at another part of the song without a change of what plays.
    ///
    /// - Parameter time: How far to go forward, or back if it is negative.
    mutating func look(by time: Double) {
        show(view.moved(window, by: time))
        isMoved = true
        isFollowing = false
    }

    /// Prepares for a change of the size of the notes.
    mutating func startZoom() {
        if let old: Range<Double> = unpulledWindow {
            // The size of a loop that a second finger ended is not the one of the drummer.
            unpulledWindow = nil
            show(isFlowing && isFollowing ? view.flow(at: scene.position, length: old.length) : old)
        }
        resizing = Resizing(
            oldWindow: window,
            oldZoom: zoom,
            share: ((scene.position - window.lowerBound) / window.length).clamped(to: 0...1),
            part: window,
            shownStart: window.lowerBound
        )
    }

    /// Makes the notes larger or smaller.
    ///
    /// The time that plays keeps its place on the stage. While a loop rests, or if that time is out of view, the place
    /// under the finger does. After the change, notes that flow glide back below the stick at its usual place.
    ///
    /// - Parameters:
    ///   - factor: How many times larger the notes get.
    ///   - x: The distance of the finger from the left edge of the stage in points.
    mutating func zoom(by factor: Double, at x: Double) {
        guard !isFlowing || !isFollowing || scene.loop != nil && !scene.isPlaying else {
            let length: Double = (window.length / factor).clamped(to: view.lengths)
            show(view.flow(at: scene.position, length: length, share: stickShare))
            keepZoom()
            return
        }
        let isAtStick: Bool = window.contains(scene.position) && scene.isPlaying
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
        show(view.kept(start..<start + length, after: resizing?.oldWindow ?? window))
        resizing?.part = start..<start + length
        resizing?.shownStart = window.lowerBound
        isMoved = true
        isFollowing = isAtStick
        keepZoom()
    }

    /// Ends a change of the size.
    ///
    /// Nearly the whole song becomes the whole song, and a loop that plays and has room comes into view as a whole.
    /// Notes that flow glide below the stick at its usual place.
    mutating func endZoom() {
        resizing = nil
        if window.length > view.end * Self.wholeShare {
            go(to: 0..<view.end, isJump: false)
            keepZoom()
            return
        }
        if scene.isSection, isFollowing, isFlowing || scene.isPlaying {
            // The section takes the new size as its own, and nothing is left to take back at the next start.
            isMoved = false
            go(to: usualPart(length: window.length), isJump: false)
            return
        }
        guard let loop: Range<Double> = scene.loop, scene.isPlaying || isFlowing, window.overlaps(loop),
            window.length >= loop.length
        else {
            if isFlowing, isFollowing {
                go(to: view.flow(at: scene.position, length: window.length), isJump: false)
            }
            return
        }
        let first: Double = max(0, loop.upperBound - window.length)
        let last: Double = max(first, min(loop.lowerBound, view.end - window.length))
        let start: Double = window.lowerBound.clamped(to: first...last)
        go(to: start..<start + window.length, isJump: false)
    }

    /// Takes back a change of the size, because the finger turned out to do something else.
    mutating func undoZoom() {
        if let resizing: Resizing {
            let old: Range<Double> = resizing.oldWindow
            show(isFlowing && isFollowing ? view.flow(at: scene.position, length: old.length) : old)
            zoom = resizing.oldZoom
        }
        resizing = nil
    }

    /// Remembers the size that the notes have after a finger changed it.
    ///
    /// Bars that the drummer marked have a size of their own, which ends with them.
    private mutating func keepZoom() {
        if !hasOwnSize {
            zoom = view.zoom(ofLength: target.length)
        }
    }

    /// Shows a part of the song for as long as a finger changes the loop.
    mutating func pull(to window: Range<Double>) {
        unpulledWindow = unpulledWindow ?? target
        show(window)
    }

    /// Lets the notes flow below the stick, which keeps its place on the stage.
    ///
    /// They stand still while the whole loop is in view. If the drummer looked at another part of it, they stand until
    /// the stick comes to its place there or leaves that part. The next round starts at once, as in the music.
    ///
    /// - Parameter old: The time that played in the last frame.
    private mutating func flow(from old: Double) {
        guard !standsStill else {
            return
        }
        let position: Double = scene.position
        let part: Range<Double> = view.flow(
            at: position,
            length: target.length,
            share: stickShare
        )
        let hasLeft: Bool = target.contains(old) && !target.contains(position)
        isFollowing = isFollowing || hasLeft || isStep(to: part)
        guard isFollowing else {
            return
        }
        if scene.isScrubbed || isStep(to: part) {
            move(to: part)
        } else {
            go(to: part, isJump: scene.loop != nil && position < old)
        }
    }

    /// Tells whether a part of the song lies so near that the notes move there with the music.
    private func isStep(to part: Range<Double>) -> Bool {
        abs(part.lowerBound - target.lowerBound) < Self.longestStep
            && abs(part.length - target.length) < Self.tolerance
    }

    /// Moves the notes with the music or with a finger; a way to another part of the song goes on.
    private mutating func move(to part: Range<Double>) {
        target = part
        if glide == nil {
            window = part
        }
    }

    /// Shows a loop that the drummer just chose, or the song after a loop.
    private mutating func fitLoop() {
        fittedLoop = scene.loop
        isSectionFitted = scene.isSection
        unpulledWindow = nil
        isMoved = false
        isFollowing = true
        go(to: usualPart(), isJump: false)
    }

    /// Shows the loop as a whole again if the drummer moved the notes or changed their size before the start.
    private mutating func fitAtStart() {
        isFollowing = true
        isMoved = false
        go(to: usualPart(), isJump: false)
    }

    /// Returns the part of the song that the stage shows as long as the drummer does not choose another one.
    private mutating func usualPart() -> Range<Double> { usualPart(length: view.length(zoom: zoom)) }

    /// Returns the part of the song that the stage shows as long as the drummer does not choose another one.
    ///
    /// The bars that the drummer marked are always in view as a whole. A section leaves the notes their size, so it is
    /// in view as a whole only if it has room.
    ///
    /// - Parameter length: The length of the part at the size that the drummer chose.
    /// - Returns: The part.
    private mutating func usualPart(length: Double) -> Range<Double> {
        let whole: Range<Double>? = scene.loop.flatMap { loop in
            scene.isSection ? view.window(around: loop, length: length) : view.window(around: loop)
        }
        isFlowing = whole == nil
        return whole ?? view.flow(at: scene.position, length: length)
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
        glide.elapsed += time ?? Glide.duration
        window = glide.window(to: target)
        self.glide = glide.isOver ? nil : glide
    }
}
