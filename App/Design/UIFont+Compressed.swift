import Notation
import UIKit

extension UIFont {
    /// The narrow font of the app, which leaves room for large letters.
    nonisolated static func compressed(size: CGFloat, weight: Weight) -> UIFont {
        .systemFont(ofSize: size, weight: weight, width: .compressed)
    }
}

extension UIFont.Weight {
    /// Translates how bold a text in a picture is.
    nonisolated init(_ weight: Label.Weight) {
        self =
            switch weight {
            case .black:
                .black

            case .bold:
                .bold

            case .semibold:
                .semibold
            }
    }
}
