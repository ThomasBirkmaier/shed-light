import Notation
import UIKit

/// The words to the left of a line in the overview: the name of a section, or the number of the first bar.
final class LineLabel: UIView {
    /// The measures of the words in points unless a comment says otherwise.
    private enum Metrics {
        /// The size of the name as a share of the line, and its limits.
        static let nameShare: CGFloat = 0.8
        static let smallestName: CGFloat = 13
        static let largestName: CGFloat = 19
        /// The largest number.
        static let largestNumber: CGFloat = 16
        /// The space between the words and the bars.
        static let gap: CGFloat = 9
        /// How much a long name shrinks.
        static let smallestScale: CGFloat = 0.7
    }

    /// The name of the section, or nothing if the section started in an earlier line.
    private let name: UILabel = .init()
    /// The number at the right.
    private let number: UILabel = .init()

    /// Creates the words of a line.
    ///
    /// - Parameters:
    ///   - name: The name of the section, or nothing if the section started in an earlier line.
    ///   - number: The number at the right, or nothing if there is no room for it.
    ///   - height: The height of the bars.
    init(name: String?, number: Int?, height: CGFloat) {
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        let size: CGFloat = min(max(height * Metrics.nameShare, Metrics.smallestName), Metrics.largestName)
        self.name.text = name
        self.name.font = .compressed(size: size, weight: .heavy)
        self.name.textColor = UIColor(resource: .ink)
        self.name.adjustsFontSizeToFitWidth = true
        self.name.minimumScaleFactor = Metrics.smallestScale
        self.number.text = number.map(String.init)
        self.number.font = .compressed(size: min(size, Metrics.largestNumber), weight: .semibold)
        self.number.textColor = UIColor(resource: .mutedInk)
        self.number.textAlignment = .right
        addSubview(self.name)
        addSubview(self.number)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        nil
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let numberWidth: CGFloat = number.intrinsicContentSize.width
        let end: CGFloat = bounds.width - Metrics.gap
        number.frame = CGRect(x: end - numberWidth, y: 0, width: numberWidth, height: bounds.height)
        name.frame = CGRect(
            x: 0,
            y: 0,
            width: max(0, end - (numberWidth > 0 ? numberWidth + Metrics.gap : 0)),
            height: bounds.height
        )
    }
}
