import UIKit

/// The names of the sections below the line of the song.
///
/// The name of the current section always stands there in full, with the bar beside it if there is room. The other
/// names make way for it.
final class SongLineLabels: UIView {
    /// The measures of the labels in points unless a comment says otherwise.
    private enum Metrics {
        static let nameSize: CGFloat = 13
        /// The size of the names in a song in which more than this share of them has no room.
        static let smallNameSize: CGFloat = 11.5
        static let cutShare: Double = 0.2
        static let barSize: CGFloat = 12
        /// The height of the names.
        static let nameHeight: CGFloat = 20
        /// The space between a name and the start and the end of its section.
        static let nameLead: CGFloat = 5
        static let nameSpace: CGFloat = 4
        /// The space between the name of the current section and what stands beside it: the bar, or another name.
        static let barSpace: CGFloat = 7
        static let currentSpace: CGFloat = 8
        /// The space at both edges of the line for the name of the current section.
        static let edge: CGFloat = 12
        /// The narrowest part of a name that still tells something.
        static let leastRoom: CGFloat = 18
    }

    /// The name of a section.
    private struct Name {
        /// The time of the section in sixteenth notes from the start of the song.
        let place: Range<Double>
        /// What shows the name.
        let label: UILabel
        /// The width of the whole name in points.
        let width: CGFloat
    }

    /// The size of all names, and their lower edge in points.
    private var nameSize: CGFloat = Metrics.nameSize
    private var end: CGFloat = 0
    /// The names from left to right.
    private var names: [Name] = []
    /// The bar that plays, beside the name of its section.
    private let bar: UILabel = .init()
    /// The index of the section that stands out, or nothing before the first one does.
    private var current: Int?

    /// Makes a label in one of the two weights.
    private static func style(_ label: UILabel, size: CGFloat, isChosen: Bool) {
        label.font = .monospacedDigitSystemFont(ofSize: size, weight: isChosen ? .semibold : .regular)
        label.textColor = isChosen ? .ink : .mutedInk
    }

    /// Returns how far below the middle of a label its letters stand.
    private static func baseline(of label: UILabel) -> CGFloat {
        (label.font.ascender + label.font.descender).half
    }

    /// Returns the width of a name in points if it is the current one, which is the widest form.
    private static func width(of name: String, size: CGFloat) -> CGFloat {
        let label: UILabel = .init()
        label.text = name
        style(label, size: size, isChosen: true)
        return label.intrinsicContentSize.width.rounded(.up)
    }

    /// Takes the names of another song.
    ///
    /// - Parameters:
    ///   - sections: The sections with their names.
    ///   - scale: The width of a sixteenth note in points.
    ///   - end: The lower edge of the names.
    func setSections(_ sections: [SongPicture.NamedSection], scale: Double, end: CGFloat) {
        for view: UIView in subviews {
            view.removeFromSuperview()
        }
        self.end = end
        current = nil
        let cut: Int = sections.count { section in
            Self.width(of: section.name, size: Metrics.nameSize)
                > section.range.length * scale - Metrics.nameLead - Metrics.nameSpace
        }
        nameSize =
            Double(cut) > Double(sections.count) * Metrics.cutShare
            ? Metrics.smallNameSize : Metrics.nameSize
        names = sections.map { section in
            let label: UILabel = .init()
            label.text = section.name
            label.lineBreakMode = .byClipping
            Self.style(label, size: nameSize, isChosen: false)
            return Name(
                place: section.range,
                label: label,
                width: Self.width(of: section.name, size: nameSize)
            )
        }
        Self.style(bar, size: Metrics.barSize, isChosen: false)
        for label: UILabel in names.map(\.label) + [bar] {
            addSubview(label)
        }
    }

    /// Shows the names at the places of their sections.
    ///
    /// - Parameters:
    ///   - camera: The view of the song.
    ///   - index: The index of the section that stands out.
    ///   - text: The bar that plays, or nothing if another section plays.
    func show(through camera: SongLineCamera, current index: Int, bar text: String?) {
        guard names.indices.contains(index) else {
            return
        }
        select(index)
        let ends: Range<CGFloat> = placeCurrent(names[index], in: camera.x(of: names[index].place))
        for (other, name): (Int, Name) in names.enumerated() where other != index {
            let section: Range<Double> = camera.x(of: name.place)
            var left: CGFloat = max(section.lowerBound + Metrics.nameLead, Metrics.edge)
            var right: CGFloat = section.upperBound - Metrics.nameSpace
            if other < index {
                right = min(right, ends.lowerBound - Metrics.currentSpace)
            } else {
                left = max(left, ends.upperBound + Metrics.currentSpace)
            }
            let width: CGFloat = min(name.width, right - left)
            // At the left edge, the next name pushes this one away.
            let isCut: Bool = section.lowerBound < 0 && width < name.width
            name.label.isHidden = left > bounds.width || width < min(name.width, Metrics.leastRoom)
            place(
                name.label,
                atX: isCut ? right - name.width : left,
                width: isCut ? name.width : max(width, 0)
            )
        }
        show(bar: text, beside: ends, until: camera.x(of: names[index].place.upperBound) - Metrics.nameSpace)
    }

    /// Lets another section stand out.
    private func select(_ index: Int) {
        guard current != index else {
            return
        }
        current = index
        for (other, name): (Int, Name) in names.enumerated() {
            Self.style(name.label, size: nameSize, isChosen: other == index)
        }
    }

    /// Puts the name of the current section at its place in full and returns the ends of it.
    ///
    /// It stays at the edge of the line while its section goes on beyond that.
    private func placeCurrent(_ name: Name, in section: Range<Double>) -> Range<CGFloat> {
        let last: CGFloat = max(section.lowerBound + Metrics.nameLead, section.upperBound - name.width)
        let left: CGFloat = min(max(section.lowerBound + Metrics.nameLead, Metrics.edge), last)
        name.label.isHidden = false
        place(name.label, atX: left, width: name.width)
        return left..<left + name.width
    }

    /// Shows the bar that plays beside the name of its section if there is room.
    private func show(bar text: String?, beside name: Range<CGFloat>, until right: CGFloat) {
        guard let text: String else {
            bar.isHidden = true
            return
        }
        if bar.text != text {
            bar.text = text
            bar.sizeToFit()
        }
        let left: CGFloat = name.upperBound + Metrics.barSpace
        bar.isHidden = left + bar.bounds.width > right
        // Both stand on the same line although their letters differ in size.
        let middle: CGFloat = end - Metrics.nameHeight.half
        let shift: CGFloat = (names.first?.label).map(Self.baseline) ?? 0
        bar.frame.origin = CGPoint(
            x: left,
            y: middle + shift - Self.baseline(of: bar) - bar.bounds.height.half
        )
    }

    /// Puts a name at its place.
    private func place(_ label: UILabel, atX x: CGFloat, width: CGFloat) {
        label.frame = CGRect(
            x: x,
            y: end - Metrics.nameHeight,
            width: width,
            height: Metrics.nameHeight
        )
    }
}
