/// A beat that sections of a song can share.
public struct Groove: Hashable, Sendable {
    private static let letters: [Character] = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ")

    /// The number of the groove in the order in which the song brings them, counted from 0.
    public let index: Int

    /// The letter of the groove; the letters start again after Z.
    public var letter: Character { Self.letters[index % Self.letters.count] }
}
