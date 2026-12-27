/// Writes MP3 files that hold only silence and say which song they are.
enum MP3File {
    /// The start of a frame with 128 kilobits per second and 44,100 samples per second.
    private static let frameStart: [UInt8] = "\u{FF}\u{FB}\u{90}\u{64}".unicodeScalars.map { sign in
        UInt8(sign.value)
    }
    /// The number of bytes of such a frame.
    private static let frameLength: Int = 417

    /// The number that stands for the front of a cover.
    private static let frontCover: UInt8 = 3
    /// The version of the tags.
    private static let version: UInt8 = 3

    /// Returns the bytes of a file.
    ///
    /// - Parameters:
    ///   - title: The title of the song.
    ///   - album: The name of its album.
    ///   - track: Its place in the album, as in "1/6".
    /// - Returns: The bytes of about one second.
    static func bytes(title: String, album: String, track: String) -> [UInt8] {
        bytes(["TIT2": title, "TALB": album, "TRCK": track])
    }

    /// Returns the bytes of a file with other tags.
    ///
    /// - Parameter texts: The text for the name of each tag, such as "TPE1" for the artist of the song.
    /// - Returns: The bytes of about one second.
    static func bytes(_ texts: KeyValuePairs<String, String>) -> [UInt8] {
        bytes(tags: texts.flatMap { name, words in text(name, words) })
    }

    /// Returns the bytes of a file with other tags and a cover.
    ///
    /// - Parameters:
    ///   - texts: The text for the name of each tag, such as "TPE1" for the artist of the song.
    ///   - picture: The bytes of a small BMP file.
    /// - Returns: The bytes of about one second.
    static func bytes(_ texts: KeyValuePairs<String, String>, picture: [UInt8]) -> [UInt8] {
        // The empty texts are the way of writing, the end of the kind and the name of the picture.
        let content: [UInt8] = [0] + Array("image/bmp".utf8) + [0, frontCover, 0] + picture
        return bytes(tags: texts.flatMap { name, words in text(name, words) } + tag("APIC", content))
    }

    /// Returns the bytes of a file with these tags.
    private static func bytes(tags: [UInt8]) -> [UInt8] {
        let frameCount: Int = 40
        let frame: [UInt8] = frameStart + .init(repeating: 0, count: frameLength - frameStart.count)
        let sound: [[UInt8]] = .init(repeating: frame, count: frameCount)
        // The size at the start uses only seven bits of each byte.
        let bits: Int = 7
        let head: [UInt8] = [version, 0, 0, 0, 0]
        let size: [UInt8] = [UInt8(tags.count >> bits), UInt8(tags.count % (1 << bits))]
        return Array("ID3".utf8) + head + size + tags + sound.flatMap(\.self)
    }

    /// Returns a tag with a short text.
    private static func text(_ name: String, _ text: String) -> [UInt8] {
        tag(name, [0] + Array(text.utf8))
    }

    /// Returns a tag with a short content.
    private static func tag(_ name: String, _ content: [UInt8]) -> [UInt8] {
        Array(name.utf8) + [0, 0, 0, UInt8(content.count), 0, 0] + content
    }
}
