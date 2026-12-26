import Notation
import UIKit

/// Everything that decides how an image of notes looks, apart from the notes themselves.
nonisolated struct Look: Equatable {
    /// The number of pixels in a point.
    let scale: CGFloat
    /// The look of the screen.
    let appearance: Appearance

    /// Reads the look of a view from its surroundings.
    init(_ traits: UITraitCollection) {
        self.init(
            scale: traits.displayScale,
            appearance: traits.userInterfaceStyle == .light ? .light : .dark
        )
    }

    /// Describes a look.
    init(scale: CGFloat, appearance: Appearance) {
        self.scale = scale
        self.appearance = appearance
    }

    /// Returns the shade of a color of the app for this look of the screen.
    func shade(of color: UIColor) -> CGColor {
        let traits: UITraitCollection = .init(userInterfaceStyle: appearance == .light ? .light : .dark)
        return color.resolvedColor(with: traits).cgColor
    }
}
