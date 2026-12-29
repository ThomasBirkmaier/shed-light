public import struct Foundation.Date

/// Tells the content of a file at one time from its content at another time, without a look into the file.
public struct FileVersion: Hashable, Codable, Sendable {
    /// The version of a file of which the iPhone knows only that it is newer than all that it has.
    public static let unknown: Self = .init(size: -1, changed: .distantFuture)
    /// The version that no file ever has.
    static let impossible: Self = .init(size: -1, changed: .distantPast)

    /// The number of bytes.
    public let size: Int
    /// When the content changed last, in whole seconds since 1970.
    ///
    /// The devices of a drummer keep fractions of a second differently. Many programs write whole seconds, so
    /// rounding down would tell two devices apart that differ by less than a microsecond.
    public let second: Int

    /// Describes a version of a file.
    ///
    /// - Parameters:
    ///   - size: The number of bytes.
    ///   - changed: When the content changed last.
    public init(size: Int, changed: Date) {
        self.size = size
        second = Int(exactly: changed.timeIntervalSince1970.rounded()) ?? 0
    }
}
