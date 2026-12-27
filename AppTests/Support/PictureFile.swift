/// Writes pictures without a pattern, in a form that holds nothing but the colors.
enum PictureFile {
    /// The number of pixels on each side.
    private static let side: Int = 4
    /// The number of bytes of a pixel: blue, green and red.
    private static let pixelLength: Int = 3
    /// The number of bits in a byte.
    private static let bitCount: Int = 8
    /// The number of bytes before the pixels, and that of the first part of them.
    private static let headLength: Int = 54
    private static let firstLength: Int = 14

    /// Returns the bytes of a gray picture.
    ///
    /// - Parameter shade: How light the picture is, from 0 for black to 255 for white.
    /// - Returns: The bytes of a BMP file.
    static func bytes(shade: UInt8) -> [UInt8] {
        let pixels: [UInt8] = .init(repeating: shade, count: side * side * pixelLength)
        let sizes: [UInt8] = [headLength + pixels.count, 0, headLength].flatMap(longNumber)
        let shape: [UInt8] = [headLength - firstLength, side, side].flatMap(longNumber)
        let form: [UInt8] = [1, pixelLength * bitCount].flatMap(shortNumber)
        let rest: [UInt8] = .init(repeating: 0, count: headLength - firstLength - shape.count - form.count)
        return Array("BM".utf8) + sizes + shape + form + rest + pixels
    }

    /// Returns the two bytes of a number, the low one first.
    private static func shortNumber(_ value: Int) -> [UInt8] {
        [UInt8(truncatingIfNeeded: value), UInt8(truncatingIfNeeded: value >> bitCount)]
    }

    /// Returns the four bytes of a number, the low ones first.
    private static func longNumber(_ value: Int) -> [UInt8] {
        shortNumber(value) + shortNumber(value >> (bitCount + bitCount))
    }
}
