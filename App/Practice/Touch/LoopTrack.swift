/// The bar lines along which an end of a loop moves, and how the view of the song makes room for them.
///
/// A place counts in sixteenth notes. All distances are points from the left edge of the view.
struct LoopTrack {
    /// A view of the song.
    struct View {
        /// The place at the left edge.
        let start: Double
        /// The points that a sixteenth note takes.
        let scale: Double

        /// Describes a view by its start and its scale.
        init(start: Double, scale: Double) {
            self.start = start
            self.scale = scale
        }

        /// Describes the view that shows a part of the song in a width.
        init(_ part: Range<Double>, ofWidth width: Double) {
            self.init(start: part.lowerBound, scale: width / part.length)
        }

        /// Returns the distance of a place from the left edge.
        func x(of place: Double) -> Double {
            (place - start) * scale
        }
    }

    /// The distance below which a bar line already is where it should be.
    private static let tolerance: Double = 0.5

    /// The places of the lines before the first bar, between the bars, and after the last one.
    let lines: [Double]
    /// The places that the view can show.
    let limits: Range<Double>
    /// The width of the view.
    let width: Double

    /// Returns a view that also shows a bar line, while another one keeps its place on the screen.
    ///
    /// - Parameters:
    ///   - view: The view before.
    ///   - line: The index of the bar line that needs room.
    ///   - fixed: The index of the bar line that keeps its place.
    ///   - space: How far inside the edge of the view the bar line comes.
    ///   - room: The room that both have between them at least.
    /// - Returns: The view, or nothing if the bar line is in view already.
    func view(
        from view: View,
        showing line: Int,
        around fixed: Int,
        inside space: Double,
        room: Double
    ) -> View? {
        line < fixed
            ? viewToLeft(from: view, showing: lines[line], around: lines[fixed], inside: space, room: room)
            : viewToRight(from: view, showing: lines[line], around: lines[fixed], inside: space, room: room)
    }

    /// Makes room for a place on the left side.
    private func viewToLeft(
        from view: View,
        showing place: Double,
        around fixed: Double,
        inside space: Double,
        room: Double
    ) -> View? {
        guard view.x(of: place) < space - Self.tolerance else {
            return nil
        }
        let x: Double = max(view.x(of: fixed), space + room)
        let scale: Double = (x - space) / (fixed - place)
        let start: Double = fixed - x / scale
        guard start < limits.lowerBound else {
            return kept(View(start: start, scale: scale))
        }
        return kept(View(start: limits.lowerBound, scale: x / (fixed - limits.lowerBound)))
    }

    /// Makes room for a place on the right side.
    private func viewToRight(
        from view: View,
        showing place: Double,
        around fixed: Double,
        inside space: Double,
        room: Double
    ) -> View? {
        guard view.x(of: place) > width - space + Self.tolerance else {
            return nil
        }
        let x: Double = min(view.x(of: fixed), width - space - room)
        let scale: Double = (width - space - x) / (place - fixed)
        let start: Double = max(limits.lowerBound, fixed - x / scale)
        guard start + width / scale > limits.upperBound else {
            return View(start: start, scale: scale)
        }
        return kept(View(start: start, scale: min(scale, (width - x) / (limits.upperBound - fixed))))
    }

    /// Returns a view that does not go beyond the limits.
    private func kept(_ view: View) -> View {
        let length: Double = min(width / view.scale, limits.length)
        // For the whole song, rounding can put this place before the lower limit, and a range must not run backwards.
        let last: Double = max(limits.lowerBound, limits.upperBound - length)
        let start: Double = view.start.clamped(to: limits.lowerBound...last)
        return View(start: start, scale: width / length)
    }
}
