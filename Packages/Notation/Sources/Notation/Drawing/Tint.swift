/// A color with its opacity, independent of any drawing library.
public struct Tint: Equatable, Sendable {
    /// The number of bits of one part of a color.
    private static let partSize: UInt32 = 8

    /// The color as three bytes for red, green and blue.
    let rgb: UInt32
    /// How much the color covers what lies below it, from 0 to 1.
    public let opacity: Double

    /// The share of red, from 0 to 1.
    public var red: Double { share(at: Self.partSize + Self.partSize) }

    /// The share of green, from 0 to 1.
    public var green: Double { share(at: Self.partSize) }

    /// The share of blue, from 0 to 1.
    public var blue: Double { share(at: 0) }

    /// Describes a color that covers everything below it.
    ///
    /// - Parameter rgb: The color as three bytes for red, green and blue.
    public init(rgb: UInt32) {
        self.init(rgb: rgb, opacity: 1)
    }

    /// Describes a color with its opacity.
    private init(rgb: UInt32, opacity: Double) {
        self.rgb = rgb
        self.opacity = opacity
    }

    /// The same color, covering a part of what the color covered before.
    func opacity(_ share: Double) -> Self {
        Self(rgb: rgb, opacity: opacity * share)
    }

    /// The share of the part of the color that starts at a bit.
    private func share(at bit: UInt32) -> Double {
        Double(UInt8(truncatingIfNeeded: rgb >> bit)) / Double(UInt8.max)
    }
}
