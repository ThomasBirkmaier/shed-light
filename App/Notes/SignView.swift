import UIKit

/// The large pale sign behind the notes: that a tap starts the song, or the beat that the count-in has reached.
final class SignView: UIView {
    /// The measures of the signs as multiples of their size unless a comment says otherwise.
    private enum Metrics {
        /// The distances of the edges of the sign for the start from its middle.
        static let left: CGFloat = 0.6
        static let right: CGFloat = 0.9
        static let halfHeight: CGFloat = 0.86
        static let radius: CGFloat = 0.1
        /// How much of the color of the text the sign has, from 0 to 1.
        static let startOpacity: Double = 0.075
        /// The size of the number and how much of the color of the text it has, from 0 to 1.
        static let numberSize: CGFloat = 3.2
        /// The width for the number as a multiple of its size: a count-in can have beats with two digits.
        static let numberWidth: CGFloat = 2
        static let numberOpacity: Double = 0.16
    }

    /// The sign for the start.
    private let start: CAShapeLayer = .init()
    /// The number of the beat.
    private let number: UILabel = .init()
    /// Lets the sign for the start come and go.
    private var fade: SignFade = .init()
    /// The place of the signs.
    var place: SignPlace? {
        didSet {
            if place != oldValue {
                arrange()
            }
        }
    }

    /// Creates a view that shows the sign for the start as soon as it has a place.
    init() {
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        number.textColor = .ink
        number.textAlignment = .center
        number.alpha = Metrics.numberOpacity
        number.isHidden = true
        layer.addSublayer(start)
        addSubview(number)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        nil
    }

    /// Shows a sign.
    ///
    /// The caller switches the animations off.
    ///
    /// - Parameters:
    ///   - sign: The sign.
    ///   - interval: The time since the frame before.
    ///   - hasMotion: Whether the sign for the start comes and goes softly.
    func show(_ sign: StageSign, after interval: TimeInterval, hasMotion: Bool) {
        fade.follow(isShown: sign == .start, after: interval, hasMotion: hasMotion)
        start.opacity = Float(Metrics.startOpacity * fade.share)
        start.setAffineTransform(CGAffineTransform(scaleX: fade.size, y: fade.size))
        start.fillColor = UIColor(resource: .ink).resolvedColor(with: traitCollection).cgColor
        if case .count(let beat) = sign {
            number.text = beat.formatted()
            number.isHidden = false
        } else {
            number.isHidden = true
        }
    }

    /// Draws the signs for their place.
    private func arrange() {
        guard let place: SignPlace else {
            return
        }
        let size: CGFloat = place.size
        let top: CGPoint = .init(x: -Metrics.left * size, y: -Metrics.halfHeight * size)
        let tip: CGPoint = .init(x: Metrics.right * size, y: 0)
        let bottom: CGPoint = .init(x: top.x, y: -top.y)
        let path: CGMutablePath = .init()
        path.move(to: CGPoint(x: top.x, y: 0))
        for (corner, next): (CGPoint, CGPoint) in [(top, tip), (tip, bottom), (bottom, top)] {
            path.addArc(tangent1End: corner, tangent2End: next, radius: Metrics.radius * size)
        }
        path.closeSubpath()
        start.path = path
        start.position = place.center
        let numberSize: CGFloat = Metrics.numberSize * size
        number.font = .monospacedDigitSystemFont(ofSize: numberSize, weight: .semibold)
        number.bounds.size = CGSize(width: numberSize * Metrics.numberWidth, height: numberSize)
        number.center = place.center
    }
}
