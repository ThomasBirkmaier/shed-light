import Foundation
import QuartzCore

/// The windows through which the line of the song shows its picture: the whole song in pale colors, and parts of it in
/// full color on a lighter ground.
final class SongLineWindows {
    /// The windows in the order from the back to the front; the gaps between the sections lie between both groups.
    private static let grounds: [SongLineCopy] = [.ground, .touchedGround, .loopGround]
    private static let hits: [SongLineCopy] = [.paleHits, .shownHits, .touchedHits, .loopHits]

    /// Holds everything.
    let layer: CALayer = .init()

    /// The windows for the copies of the picture.
    private let windows: [SongLineCopy: CALayer] = .init(
        uniqueKeysWithValues: SongLineCopy.allCases.map { copy in (copy, CALayer()) }
    )
    /// The ground of the bars that repeat.
    private let loopColor: CALayer = .init()
    /// The ground of the section under a finger, which goes on softly above and below the drawing.
    private let touchedColor: CAGradientLayer = .init()
    /// The gaps between the sections.
    private let gaps: CAShapeLayer = .init()
    /// The heights of the parts of the line.
    private var heights: SongLineHeights = .init(line: 0, foot: 0)
    /// The images of the song.
    private var sheet: SongLineSheet?
    /// The images for another width of a sixteenth note, until they are ready.
    private var nextSheet: SongLineSheet?
    /// The width of a sixteenth note in the last frame, and the one for which the gaps are drawn, in points.
    private var lastScale: Double = 0
    private var gapScale: Double = 0

    /// Tells whether the windows show a song.
    var isEmpty: Bool { sheet == nil }

    /// Creates windows without a song.
    init() {
        for window: CALayer in windows.values {
            window.anchorPoint = .zero
            window.masksToBounds = true
        }
        for copy: SongLineCopy in Self.grounds {
            switch copy {
            case .loopGround:
                layer.addSublayer(loopColor)

            case .touchedGround:
                layer.addSublayer(touchedColor)

            default:
                break
            }
            add(copy)
        }
        layer.addSublayer(gaps)
        Self.hits.forEach(add)
    }

    /// Adds the window for a copy in front of all others.
    private func add(_ copy: SongLineCopy) {
        if let window: CALayer = windows[copy] {
            layer.addSublayer(window)
        }
    }

    /// Prepares the windows for another song, another size or another look of the screen.
    func reset(heights: SongLineHeights, look: Look) {
        self.heights = heights
        sheet?.remove()
        nextSheet?.remove()
        sheet = nil
        nextSheet = nil
        lastScale = 0
        gapScale = 0
        CATransaction.withoutAnimation {
            let light: CGColor = look.shade(of: .loopGround)
            let clear: CGColor? = light.copy(alpha: 0)
            loopColor.backgroundColor = light
            gaps.fillColor = look.shade(of: .stage)
            touchedColor.colors = [clear, light, light, heights.foot > 0 ? light : clear].compactMap(\.self)
            let ends: [Double] = [0, heights.top / heights.line, heights.base / heights.line, 1]
            touchedColor.locations = ends.map { end in
                // swiftlint:disable:next legacy_objc_type - The layer takes no other type.
                NSNumber(value: end)
            }
        }
    }

    /// Moves the images of the song, and orders new ones when they have another size for good.
    func show(_ picture: SongPicture, through camera: SongLineCamera, look: Look) {
        let scale: Double = camera.layout.scale
        let isAtRest: Bool = scale == lastScale
        lastScale = scale
        if (nextSheet ?? sheet)?.scale != scale, sheet == nil || isAtRest {
            nextSheet = SongLineSheet(of: picture, scale: scale, height: heights.drawing, look: look)
        }
        sheet?.show(camera.visible, scale: scale)
        nextSheet?.show(camera.visible, scale: scale)
        if let next: SongLineSheet = nextSheet, sheet == nil || next.isReady {
            sheet?.remove()
            for (copy, images): (SongLineCopy, CALayer) in next.layers {
                windows[copy]?.addSublayer(images)
            }
            sheet = next
            nextSheet = nil
        }
        gaps.position.x = camera.x(of: 0)
        if scale != gapScale {
            gapScale = scale
            gaps.path = path(of: SongLineGaps.places(between: picture.sections, scale: scale))
        }
    }

    /// Moves the whole song.
    ///
    /// - Parameters:
    ///   - camera: The view of the song.
    ///   - opacity: How much of the color of the hits is there.
    func showSong(through camera: SongLineCamera, opacity: Double) {
        show(camera.visible, in: [.ground, .paleHits], through: camera, opacity: 1)
        windows[.paleHits]?.opacity = Float(opacity)
    }

    /// Moves the bars that the notes above the line show.
    ///
    /// - Parameters:
    ///   - part: The bars, or nothing if they do not stand out.
    ///   - camera: The view of the song.
    func showNotes(_ part: Range<Double>?, through camera: SongLineCamera) {
        show(part, in: [.shownHits], through: camera, opacity: 1)
    }

    /// Moves the section that a finger touches.
    ///
    /// - Parameters:
    ///   - part: The section, or nothing if a finger touches none.
    ///   - camera: The view of the song.
    func showTouched(_ part: Range<Double>?, through camera: SongLineCamera) {
        show(part, in: [.touchedGround, .touchedHits], through: camera, opacity: 1)
        touchedColor.isHidden = part == nil
        if let part: Range<Double> {
            touchedColor.frame = frame(of: part, from: 0, to: heights.line, through: camera)
        }
    }

    /// Moves the bars that repeat.
    ///
    /// - Parameters:
    ///   - part: The bars, or nothing if none repeat.
    ///   - camera: The view of the song.
    ///   - opacity: How much of them is there.
    func showLoop(_ part: Range<Double>?, through camera: SongLineCamera, opacity: Double) {
        show(part, in: [.loopGround, .loopHits], through: camera, opacity: opacity)
        loopColor.isHidden = part == nil
        loopColor.opacity = Float(opacity)
        if let part: Range<Double> {
            loopColor.frame = frame(of: part, from: heights.top, to: heights.base, through: camera)
        }
    }

    /// Lets some windows show a part of the song at its place, or hides them.
    private func show(
        _ part: Range<Double>?,
        in copies: [SongLineCopy],
        through camera: SongLineCamera,
        opacity: Double
    ) {
        for window: CALayer in copies.compactMap({ copy in windows[copy] }) {
            window.isHidden = part == nil
            window.opacity = Float(opacity)
            if let part: Range<Double> {
                let frame: CGRect = frame(of: part, from: heights.top, to: heights.base, through: camera)
                window.bounds = CGRect(
                    x: part.lowerBound * camera.layout.scale,
                    y: 0,
                    width: frame.width,
                    height: frame.height
                )
                window.position = frame.origin
            }
        }
    }

    /// Returns the place of a part of the song between two heights.
    private func frame(
        of part: Range<Double>,
        from top: CGFloat,
        to base: CGFloat,
        through camera: SongLineCamera
    ) -> CGRect {
        let line: Range<Double> = camera.x(of: part)
        return CGRect(x: line.lowerBound, y: top, width: line.length, height: base - top)
    }

    /// Returns the form of the gaps, which go through the whole ground of the line.
    private func path(of places: [Range<Double>]) -> CGPath {
        let path: CGMutablePath = .init()
        for place: Range<Double> in places {
            path.addRect(
                CGRect(
                    x: place.lowerBound,
                    y: -SongGround.reach,
                    width: place.length,
                    height: heights.line + SongGround.reach + SongGround.reach
                )
            )
        }
        return path
    }
}
