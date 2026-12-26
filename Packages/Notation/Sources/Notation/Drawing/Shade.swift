/// A color that covers everything below it, independent of any drawing library.
public struct Shade: Equatable, Sendable {
    /// The number of bits of one part of a color.
    private static let partSize: UInt32 = 8

    /// The color as three bytes for red, green and blue.
    let rgb: UInt32

    /// The share of red, from 0 to 1.
    public var red: Double { share(at: Self.partSize + Self.partSize) }

    /// The share of green, from 0 to 1.
    public var green: Double { share(at: Self.partSize) }

    /// The share of blue, from 0 to 1.
    public var blue: Double { share(at: 0) }

    /// The share of the part of the color that starts at a bit.
    private func share(at bit: UInt32) -> Double {
        Double(UInt8(truncatingIfNeeded: rgb >> bit)) / Double(UInt8.max)
    }
}
