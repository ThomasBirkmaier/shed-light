import CoreText
import Notation
import UIKit

/// Draws the marks of a picture into an image.
nonisolated enum MarkPainter {
    /// The number of bits for each color of a pixel.
    private static let bitsPerComponent: Int = 8

    /// Draws marks into an image.
    ///
    /// - Parameters:
    ///   - marks: The marks in the order in which they are drawn.
    ///   - frame: The part of the picture that the image shows, in points.
    ///   - look: The number of pixels in a point and the look of the screen.
    /// - Returns: The image, or nothing if the frame is empty.
    static func image(of marks: [Mark], in frame: CGRect, look: Look) -> CGImage? {
        let scale: CGFloat = look.scale
        let width: Int = .init((frame.width * scale).rounded(.up))
        let height: Int = .init((frame.height * scale).rounded(.up))
        guard width > 0, height > 0, let space: CGColorSpace = .init(name: CGColorSpace.sRGB) else {
            return nil
        }
        let layout: CGBitmapInfo = .init(
            rawValue: CGImageAlphaInfo.premultipliedFirst.rawValue
                | CGImageByteOrderInfo.order32Little.rawValue
        )
        let context: CGContext? = unsafe .init(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: bitsPerComponent,
            bytesPerRow: 0,
            space: space,
            bitmapInfo: layout
        )
        guard let context: CGContext else {
            return nil
        }
        // The marks count from the top, a bitmap counts from the bottom.
        context.translateBy(x: 0, y: CGFloat(height))
        context.scaleBy(x: scale, y: -scale)
        context.translateBy(x: -frame.minX, y: -frame.minY)
        draw(marks, in: context, appearance: look.appearance)
        return context.makeImage()
    }

    /// Draws marks into a context whose places count from the top.
    ///
    /// - Parameters:
    ///   - marks: The marks in the order in which they are drawn.
    ///   - context: The context.
    ///   - appearance: The look of the screen.
    static func draw(_ marks: [Mark], in context: CGContext, appearance: Appearance) {
        for mark: Mark in marks {
            draw(mark, in: context, appearance: appearance)
        }
    }

    /// Returns the path along an outline.
    static func path(of outline: Outline) -> CGPath {
        switch outline {
        case .box(let box, let left, let right):
            roundedPath(box, left: left, right: right)

        case .ellipse(let box, let tilt):
            ellipsePath(CGRect(box), tilt: tilt)

        case .line(let points, let isClosed):
            linePath(points, isClosed: isClosed)

        case .wave(let points):
            wavePath(points)
        }
    }

    /// Draws one mark.
    private static func draw(_ mark: Mark, in context: CGContext, appearance: Appearance) {
        switch mark {
        case .fill(let outline, let tint):
            context.setFillColor(CGColor.tint(tint, in: appearance))
            context.addPath(path(of: outline))
            context.fillPath()

        case .label(let label):
            draw(label, in: context, appearance: appearance)

        case .stroke(let outline, let tint, let width):
            context.setStrokeColor(CGColor.tint(tint, in: appearance))
            context.setLineWidth(width)
            context.setLineCap(.round)
            context.setLineJoin(.round)
            context.addPath(path(of: outline))
            context.strokePath()
        }
    }

    /// Draws a text that starts at its origin.
    private static func draw(_ label: Label, in context: CGContext, appearance: Appearance) {
        let attributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: label.size, weight: UIFont.Weight(label.weight)),
            .foregroundColor: CGColor.tint(label.tint, in: appearance)
        ]
        let line: CTLine = CTLineCreateWithAttributedString(
            NSAttributedString(string: label.text, attributes: attributes)
        )
        context.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
        context.textPosition = CGPoint(x: label.origin.x, y: label.origin.y)
        CTLineDraw(line, context)
    }

    /// Returns the path along a box whose left and right corners are rounded in their own way.
    private static func roundedPath(_ box: Box, left: Double, right: Double) -> CGPath {
        let frame: CGRect = .init(box)
        let path: CGMutablePath = .init()
        path.move(to: CGPoint(x: frame.midX, y: frame.minY))
        let topRight: CGPoint = .init(x: frame.maxX, y: frame.minY)
        let bottomRight: CGPoint = .init(x: frame.maxX, y: frame.maxY)
        let bottomLeft: CGPoint = .init(x: frame.minX, y: frame.maxY)
        path.addArc(tangent1End: topRight, tangent2End: bottomRight, radius: right)
        path.addArc(tangent1End: bottomRight, tangent2End: bottomLeft, radius: right)
        path.addArc(tangent1End: bottomLeft, tangent2End: frame.origin, radius: left)
        path.addArc(tangent1End: frame.origin, tangent2End: topRight, radius: left)
        path.closeSubpath()
        return path
    }

    /// Returns the path from point to point.
    private static func linePath(_ points: [Point], isClosed: Bool) -> CGPath {
        let path: CGMutablePath = .init()
        path.addLines(between: points.map { point in CGPoint(x: point.x, y: point.y) })
        if isClosed {
            path.closeSubpath()
        }
        return path
    }

    /// Returns the path of an ellipse that is turned around its middle.
    private static func ellipsePath(_ frame: CGRect, tilt: Double) -> CGPath {
        let turn: CGAffineTransform = .init(translationX: frame.midX, y: frame.midY)
            .rotated(by: tilt)
            .translatedBy(x: -frame.midX, y: -frame.midY)
        let path: CGMutablePath = .init()
        path.addEllipse(in: frame, transform: turn)
        return path
    }

    /// Returns the path of a soft line that runs level at each of its points.
    private static func wavePath(_ points: [Point]) -> CGPath {
        let path: CGMutablePath = .init()
        guard let start: Point = points.first else {
            return path
        }
        path.move(to: CGPoint(x: start.x, y: start.y))
        for (point, next): (Point, Point) in zip(points, points.dropFirst()) {
            let sum: CGFloat = point.x + next.x
            let middle: CGFloat = sum.half
            path.addCurve(
                to: CGPoint(x: next.x, y: next.y),
                control1: CGPoint(x: middle, y: point.y),
                control2: CGPoint(x: middle, y: next.y)
            )
        }
        return path
    }
}

extension CGRect {
    /// Translates a box of a picture.
    nonisolated init(_ box: Box) {
        self.init(x: box.x, y: box.y, width: box.width, height: box.height)
    }
}

extension CGColor {
    /// Translates the color of a mark for a look of the screen.
    nonisolated static func tint(_ tint: Tint, in appearance: Appearance) -> CGColor {
        let shade: Shade = tint.shade(in: appearance)
        return CGColor(srgbRed: shade.red, green: shade.green, blue: shade.blue, alpha: tint.opacity)
    }
}

extension UIFont.Weight {
    /// Translates how bold a text in a picture is.
    nonisolated init(_ weight: Label.Weight) {
        self =
            switch weight {
            case .regular:
                .regular

            case .semibold:
                .semibold
            }
    }
}
