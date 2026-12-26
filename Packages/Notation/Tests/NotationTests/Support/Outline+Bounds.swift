@testable import Notation

extension Outline {
    /// The smallest box around the outline, or nothing if it has no points.
    var bounds: Box? {
        switch self {
        case .box(let box, _, _), .ellipse(let box, _):
            return box

        case .line(let points, _), .wave(let points):
            guard
                let left = points.map(\.x).min(),
                let right = points.map(\.x).max(),
                let top = points.map(\.y).min(),
                let bottom = points.map(\.y).max()
            else {
                return nil
            }
            return Box(x: left, y: top, width: right - left, height: bottom - top)
        }
    }
}
