/// A color of a mark, which has another shade on a light ground than on a dark one.
public struct Tint: Equatable, Sendable {
    /// The shade on a light ground.
    private let light: Shade
    /// The shade on a dark ground.
    private let dark: Shade
    /// How much the color covers what lies below it, from 0 to 1.
    public let opacity: Double

    /// Describes a color that covers everything below it.
    ///
    /// - Parameters:
    ///   - light: The shade on a light ground as three bytes for red, green and blue.
    ///   - dark: The shade on a dark ground as three bytes for red, green and blue.
    init(light: UInt32, dark: UInt32) {
        self.init(light: Shade(rgb: light), dark: Shade(rgb: dark), opacity: 1)
    }

    /// Describes a color with its opacity.
    private init(light: Shade, dark: Shade, opacity: Double) {
        self.light = light
        self.dark = dark
        self.opacity = opacity
    }

    /// The shade of the color for a look of the screen.
    public func shade(in appearance: Appearance) -> Shade {
        appearance == .light ? light : dark
    }

    /// The same color, covering a part of what the color covered before.
    func opacity(_ share: Double) -> Self {
        Self(light: light, dark: dark, opacity: opacity * share)
    }
}
