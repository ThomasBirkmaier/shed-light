import PracticeCore
import UIKit

/// The names of the sections and the numbers of the fills below the line of the song.
final class SongLineLabels: UIView {
    /// The measures of the labels in points unless a comment says otherwise.
    private enum Metrics {
        static let nameSize: CGFloat = 13
        static let numberSize: CGFloat = 12
        /// The height of the numbers and the middle of them below the line.
        static let numberHeight: CGFloat = 16
        static let numberMiddle: CGFloat = 12
        /// The height of the names, which stand at the bottom.
        static let nameHeight: CGFloat = 20
        /// The space between a name and the start and the end of its section.
        static let nameLead: CGFloat = 4
        static let nameSpace: CGFloat = 8
        /// The space at the left edge for the name of a section that started before.
        static let edge: CGFloat = 12
        /// The smallest distance between two numbers.
        static let numberDistance: CGFloat = 17
        /// The narrowest section with a name.
        static let leastRoom: CGFloat = 18
    }

    /// The number of a fill at its place.
    private struct Number {
        /// Tells the fill from the others.
        let id: SpotID
        /// The middle of the fill in bars.
        let place: Double
        /// What shows the number.
        let label: UILabel
    }

    /// The name of a section at its place.
    private struct Name {
        /// The section in bars.
        let place: Range<Double>
        /// What shows the name.
        let label: UILabel
        /// The width of the whole name in points.
        let width: CGFloat
    }

    /// The numbers from left to right.
    private var numbers: [Number] = []
    /// The names from left to right.
    private var names: [Name] = []

    /// The height of the drawing above the labels.
    var drawingHeight: CGFloat = 0

    /// Makes a label in one of the two weights.
    private static func style(_ label: UILabel, size: CGFloat, isChosen: Bool) {
        label.font = .monospacedDigitSystemFont(ofSize: size, weight: isChosen ? .semibold : .regular)
        label.textColor = isChosen ? .ink : .mutedInk
    }

    /// Takes the names and the numbers of another song.
    func setSong(_ song: Song) {
        for view: UIView in subviews {
            view.removeFromSuperview()
        }
        numbers = song.spots.map { spot in
            let label: UILabel = .init()
            label.text = String(spot.number)
            label.textAlignment = .center
            Self.style(label, size: Metrics.numberSize, isChosen: false)
            return Number(id: spot.id, place: song.barPlaces(of: spot.range).middle, label: label)
        }
        names = song.sections.map { section in
            let label: UILabel = .init()
            label.text = song.name(of: section)
            // The bold name is the widest one.
            Self.style(label, size: Metrics.nameSize, isChosen: true)
            let width: CGFloat = label.intrinsicContentSize.width.rounded(.up)
            Self.style(label, size: Metrics.nameSize, isChosen: false)
            let place: Range<Double> = Double(section.bars.lowerBound)..<Double(section.bars.upperBound)
            return Name(place: place, label: label, width: width)
        }
        for label: UILabel in numbers.map(\.label) + names.map(\.label) {
            addSubview(label)
        }
    }

    /// Lets the chosen fill and the current section stand out.
    func select(fill: SpotID?, section: Int) {
        for number: Number in numbers {
            Self.style(number.label, size: Metrics.numberSize, isChosen: number.id == fill)
        }
        for (index, name): (Int, Name) in names.enumerated() {
            Self.style(name.label, size: Metrics.nameSize, isChosen: index == section)
        }
    }

    /// Puts all labels at their places.
    ///
    /// - Parameters:
    ///   - chosen: The fill whose number shows in any case, or nothing.
    ///   - x: Returns the distance of a place in the song from the left edge.
    func place(chosen: SpotID?, x: (Double) -> Double) {
        var last: CGFloat = -.greatestFiniteMagnitude
        for number: Number in numbers {
            let middle: CGFloat = x(number.place)
            let hasRoom: Bool = middle - last >= Metrics.numberDistance || number.id == chosen
            number.label.isHidden = !hasRoom || middle < 0 || middle > bounds.width
            if hasRoom {
                last = middle
            }
            number.label.frame = CGRect(
                x: middle - Metrics.numberHeight,
                y: drawingHeight + Metrics.numberMiddle - Metrics.numberHeight.half,
                width: Metrics.numberHeight + Metrics.numberHeight,
                height: Metrics.numberHeight
            )
        }
        for name: Name in names {
            let start: CGFloat = x(name.place.lowerBound)
            let end: CGFloat = x(name.place.upperBound) - Metrics.nameSpace
            let width: CGFloat = min(name.width, end - start - Metrics.nameLead)
            // The name stays at the edge until the next one pushes it away.
            let left: CGFloat = min(max(start + Metrics.nameLead, Metrics.edge), end - width)
            name.label.isHidden = width < Metrics.leastRoom || end < 0 || start > bounds.width
            name.label.frame = CGRect(
                x: left,
                y: bounds.height - Metrics.nameHeight,
                width: max(width, 0),
                height: Metrics.nameHeight
            )
        }
    }
}
