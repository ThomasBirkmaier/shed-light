import Foundation

/// What a recording says about itself, as music programs and stores write it into the file.
nonisolated struct SongTags: Equatable, Sendable {
    /// How many numbers an M4A file stores for the place of a song in its album.
    private static let storedNumberCount: Int = 4
    /// The number of bytes of each of them.
    private static let storedNumberSize: Int = 2

    /// The title of the song, or nothing if the file does not name it.
    var title: String?
    /// The artist of the album, or else that of the song, or nothing if the file names neither.
    var artist: String?
    /// The name of the album, or nothing if the file does not name it.
    var album: String?
    /// The place of the song in the album, or nothing if the file does not name it.
    var track: Int?

    /// Reads the place of a song in its album as an M4A file stores it: as four numbers, the higher byte first.
    ///
    /// The second one is the place, the third one the number of songs in the album.
    ///
    /// - Parameter data: The stored value.
    /// - Returns: The place, or nothing if the file names none.
    static func track(in data: Data) -> Int? {
        let numbers: [Int] = stride(from: 0, to: data.count, by: storedNumberSize).map { index in
            data.dropFirst(index).prefix(storedNumberSize).reduce(0) { number, byte in
                number << UInt8.bitWidth + Int(byte)
            }
        }
        guard numbers.count == storedNumberCount, numbers[0] == 0, numbers[1] > 0 else {
            return nil
        }
        return numbers[1]
    }
}
