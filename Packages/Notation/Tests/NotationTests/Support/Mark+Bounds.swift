@testable import Notation

extension Mark {
    /// The smallest box around everything that the mark covers, or nothing for a text.
    var bounds: Box? {
        switch self {
        case .fill(let outline, _):
            outline.bounds

        case .label:
            nil

        case .stroke(let outline, _, let width):
            outline.bounds.map { box in
                Box(
                    x: box.x - width.half,
                    y: box.y - width.half,
                    width: box.width + width,
                    height: box.height + width
                )
            }
        }
    }

    /// The color of the mark.
    var tint: Tint {
        switch self {
        case .fill(_, let tint), .stroke(_, let tint, _):
            tint

        case .label(let label):
            label.tint
        }
    }
}
