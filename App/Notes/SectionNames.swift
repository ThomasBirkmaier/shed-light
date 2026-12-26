import Notation
import UIKit

/// The names of the sections above the notes, each at the start of its section.
final class SectionNames: UIView {
    /// The measures of the names in points.
    private enum Metrics {
        static let size: CGFloat = 12
        /// The upper edge of the names below that of the notes, and their height.
        static let top: CGFloat = 18
        static let height: CGFloat = 16
        /// The space between a name and the start and the end of its section.
        static let lead: CGFloat = 4
        static let trail: CGFloat = 5
        /// The narrowest section with a name.
        static let leastRoom: CGFloat = 14
        /// The width of a bar below which the bars have no numbers, so the names may use their height too.
        static let narrowBar: CGFloat = 15
        /// The upper edges of the names if they then stand on two heights.
        static let highTop: CGFloat = 8
        static let lowTop: CGFloat = 22
        static let heightCount: Int = 2
    }

    /// The name of a section at its place.
    private struct Name {
        /// The time of the section in sixteenth notes from the start of the song.
        let range: Range<Double>
        /// What shows the name.
        let label: UILabel
        /// The width of the whole name.
        let width: CGFloat
    }

    /// The names from left to right.
    private var names: [Name] = []
    /// The length of the shortest bar in sixteenth notes.
    private var shortestBar: Double = 0

    /// Creates an empty view.
    init() {
        super.init(frame: .zero)
        isUserInteractionEnabled = false
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        nil
    }

    /// Takes the names of another song.
    func setSections(of picture: SongPicture) {
        shortestBar = picture.song.measures.map(\.range.length).min() ?? 0
        for view: UIView in subviews {
            view.removeFromSuperview()
        }
        names = picture.sections.map { section in
            let label: UILabel = .init()
            label.text = section.name
            label.font = .systemFont(ofSize: Metrics.size, weight: .semibold)
            label.textColor = .ink
            addSubview(label)
            let width: CGFloat = label.intrinsicContentSize.width.rounded(.up)
            return Name(range: section.range, label: label, width: width)
        }
    }

    /// Puts all names at their places; a name that has no room is cut.
    ///
    /// If the whole song is so small that names do not fit side by side, they stand on two heights. So each of them has
    /// the room of two sections.
    ///
    /// - Parameters:
    ///   - top: The upper edge of the notes.
    ///   - x: Returns the distance of a time from the left edge.
    func place(below top: CGFloat, x: (Double) -> Double) {
        func room(from first: Name, to last: Name) -> CGFloat {
            x(last.range.upperBound) - x(first.range.lowerBound) - Metrics.lead - Metrics.trail
        }
        let isStepped: Bool =
            x(shortestBar) - x(0) < Metrics.narrowBar
            && names.contains { name in name.width > room(from: name, to: name) }
        for (index, name): (Int, Name) in names.enumerated() {
            let start: CGFloat = x(name.range.lowerBound) + Metrics.lead
            let next: Int = isStepped ? min(index + 1, names.count - 1) : index
            let width: CGFloat = room(from: name, to: names[next])
            let isHigh: Bool = index.isMultiple(of: Metrics.heightCount)
            let stepTop: CGFloat = isHigh ? Metrics.highTop : Metrics.lowTop
            name.label.isHidden = width < Metrics.leastRoom || start + width < 0 || start > bounds.width
            name.label.frame = CGRect(
                x: start,
                y: top + (isStepped ? stepTop : Metrics.top),
                width: min(name.width, max(width, 0)),
                height: Metrics.height
            )
        }
    }
}
