import Foundation

/// Writes a small audio file with short clicks.
enum WAVFile {
    /// The number of samples per second.
    private static let sampleRate: Int = 48_000
    /// The number of bytes of a sample, and the number of its bits.
    private static let sampleSize: Int = 2
    private static let sampleBits: Int = 16
    /// The number of bytes that describe the format, and the number of bytes between the size and the samples.
    private static let formatSize: Int = 16
    private static let headSize: Int = 36
    /// The number of samples of a click.
    private static let clickLength: Int = 480
    /// The largest and the smallest value of a click.
    private static let loudness: Int16 = 16_000

    /// Returns the bytes of a file with one channel.
    ///
    /// - Parameters:
    ///   - clicks: The times of the clicks in seconds.
    ///   - duration: The length of the file in seconds.
    /// - Returns: A file with samples of 16 bits.
    static func bytes(clicks: [Double], duration: Double) -> [UInt8] {
        var samples: [Int16] = .init(repeating: 0, count: Int(duration * Double(sampleRate)))
        for click: Double in clicks {
            let start: Int = .init(click * Double(sampleRate))
            for index: Int in 0..<clickLength where samples.indices.contains(start + index) {
                let fading: Int = clickLength - index
                let value: Int = .init(loudness) * fading / clickLength
                samples[start + index] = .init(index.isMultiple(of: sampleSize) ? value : -value)
            }
        }
        let size: Int = samples.count * sampleSize
        return Array("RIFF".utf8) + word(headSize + size) + Array("WAVEfmt ".utf8) + word(formatSize)
            + half(1) + half(1) + word(sampleRate) + word(sampleRate * sampleSize)
            + half(sampleSize) + half(sampleBits) + Array("data".utf8) + word(size)
            + samples.flatMap { sample in half(Int(UInt16(bitPattern: sample))) }
    }

    /// Writes a number with four bytes, the lowest one first.
    private static func word(_ number: Int) -> [UInt8] {
        half(number & Int(UInt16.max)) + half(number >> sampleBits)
    }

    /// Writes a number with two bytes, the lowest one first.
    private static func half(_ number: Int) -> [UInt8] {
        [UInt8(number & Int(UInt8.max)), UInt8(number >> UInt8.bitWidth)]
    }
}
