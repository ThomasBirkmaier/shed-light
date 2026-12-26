import Foundation

@testable import Notation

/// Marks as an SVG file, so that a picture can be compared line by line and opened in a browser.
struct VectorPicture {
    /// The factor that moves two decimals before the point.
    private static let precision: Double = 100

    /// The width of the picture in points.
    let width: Double
    /// The height of the picture in points.
    let height: Double
    /// The look of the screen.
    let appearance: Appearance
    /// The marks with the opacity of their layer, in the order in which they are drawn.
    private(set) var elements: [String] = []

    /// The text of the SVG file.
    var text: String {
        let head = """
            <svg xmlns="http://www.w3.org/2000/svg" width="\(number(width))" height="\(number(height))" \
            font-family="Inter">
            """
        let ground = "<rect width=\"100%\" height=\"100%\" \(fill(Palette.stage))/>"
        return ([head, ground] + elements + ["</svg>", ""]).joined(separator: "\n")
    }

    /// Starts an empty picture.
    init(width: Double, height: Double, appearance: Appearance) {
        self.width = width
        self.height = height
        self.appearance = appearance
    }

    /// Draws marks from an upper left corner on, and only those between two distances from it to the right.
    mutating func draw(
        _ marks: [Mark],
        at corner: Point,
        opacity: Double,
        visible: ClosedRange<Double>?
    ) {
        let place = "translate(\(number(corner.x)) \(number(corner.y)))"
        let shift = "transform=\"\(place)\" opacity=\"\(number(opacity))\""
        if let visible {
            let name = "clip\(elements.count)"
            let start = "x=\"\(number(visible.lowerBound))\""
            let extent = "width=\"\(number(visible.upperBound - visible.lowerBound))\""
            let window = "<rect \(start) \(extent) y=\"0\" height=\"\(number(height))\"/>"
            elements.append("<clipPath id=\"\(name)\">\(window)</clipPath>")
            elements.append("<g \(shift) clip-path=\"url(#\(name))\">")
        } else {
            elements.append("<g \(shift)>")
        }
        elements += marks.map(element)
        elements.append("</g>")
    }

    /// The element for one mark.
    private func element(for mark: Mark) -> String {
        switch mark {
        case .fill(let outline, let tint):
            return "<path d=\"\(path(outline))\" \(fill(tint))/>"

        case .stroke(let outline, let tint, let lineWidth):
            let color = "stroke=\"\(hex(tint))\" stroke-opacity=\"\(number(tint.opacity))\""
            let ends = "stroke-linecap=\"round\" stroke-linejoin=\"round\""
            let line = "stroke-width=\"\(number(lineWidth))\" \(ends)"
            return "<path d=\"\(path(outline))\" fill=\"none\" \(color) \(line)/>"

        case .label(let label):
            let place = "x=\"\(number(label.origin.x))\" y=\"\(number(label.origin.y))\""
            let font = "font-size=\"\(number(label.size))\" font-weight=\"\(label.weight.rawValue)\""
            return "<text \(place) \(font) \(fill(label.tint))>\(label.text)</text>"
        }
    }

    /// The course of an outline.
    private func path(_ outline: Outline) -> String {
        switch outline {
        case .box(let box, let left, let right):
            return roundedPath(box, left: left, right: right)

        case .ellipse(let box, let tilt):
            let turn = number(Measurement(value: tilt, unit: UnitAngle.radians).converted(to: .degrees).value)
            let radii = "\(number(box.width.half)) \(number(box.height.half)) \(turn) 1 1"
            let middle = Point(x: box.x + box.width.half, y: box.y + box.height.half)
            let reach = Point(x: box.width.half * cos(tilt), y: box.width.half * sin(tilt))
            let left = "\(number(middle.x - reach.x)) \(number(middle.y - reach.y))"
            let right = "\(number(middle.x + reach.x)) \(number(middle.y + reach.y))"
            return "M\(left)A\(radii) \(right)A\(radii) \(left)Z"

        case .line(let points, let isClosed):
            let course = points.map { "\(number($0.x)) \(number($0.y))" }.joined(separator: "L")
            return "M\(course)\(isClosed ? "Z" : "")"

        case .wave(let points):
            let start = points.first.map { "M\(number($0.x)) \(number($0.y))" } ?? ""
            let turns = zip(points, points.dropFirst()).map { point, next in
                let middle = number((point.x + next.x).half)
                let end = "\(number(next.x)) \(number(next.y))"
                return "C\(middle) \(number(point.y)) \(middle) \(number(next.y)) \(end)"
            }
            return start + turns.joined()
        }
    }

    /// The course of a box with rounded corners.
    private func roundedPath(_ box: Box, left: Double, right: Double) -> String {
        let end = box.x + box.width
        let bottom = box.y + box.height
        return [
            "M\(number(box.x + left)) \(number(box.y))",
            "H\(number(end - right))",
            "A\(number(right)) \(number(right)) 0 0 1 \(number(end)) \(number(box.y + right))",
            "V\(number(bottom - right))",
            "A\(number(right)) \(number(right)) 0 0 1 \(number(end - right)) \(number(bottom))",
            "H\(number(box.x + left))",
            "A\(number(left)) \(number(left)) 0 0 1 \(number(box.x)) \(number(bottom - left))",
            "V\(number(box.y + left))",
            "A\(number(left)) \(number(left)) 0 0 1 \(number(box.x + left)) \(number(box.y))",
            "Z"
        ].joined()
    }

    /// The attributes that fill a shape with a color.
    private func fill(_ tint: Tint) -> String {
        "fill=\"\(hex(tint))\" fill-opacity=\"\(number(tint.opacity))\""
    }

    /// A color without its opacity.
    private func hex(_ tint: Tint) -> String {
        String(format: "#%06X", tint.shade(in: appearance).rgb)
    }

    /// A number with two decimals at most, so that the last bits of a calculation do not matter.
    private func number(_ value: Double) -> String {
        let rounded = (value * Self.precision).rounded() / Self.precision
        return rounded == rounded.rounded() ? String(Int(rounded)) : String(rounded)
    }
}
