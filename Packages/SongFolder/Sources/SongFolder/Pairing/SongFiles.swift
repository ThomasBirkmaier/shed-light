public import struct Foundation.URL

/// The files of one song.
public struct SongFiles: Hashable, Sendable {
    /// The name by which the song is known until the drummer gives it another one.
    public let name: String
    /// The name of the album that the song comes from, or nothing for a single song.
    public var album: String?
    /// The file with the drums, the tempo and the sections.
    public let midi: URL
    /// The file with the band, or nothing if the song has none.
    public let audio: URL?
    /// The file with only the drums, or nothing if the song has none.
    public let drums: URL?
    /// The names that the files of a song in the library had when they came in; files from earlier times have none.
    public var originalNames: [SongPart: String] = [:]

    /// The recordings that the song has.
    public var recordings: [URL] { [audio, drums].compactMap(\.self) }

    /// Names the files of a song.
    ///
    /// - Parameters:
    ///   - name: The name of the song.
    ///   - album: The name of the album, or nothing for a single song.
    ///   - midi: The file with the notes.
    ///   - audio: The file with the band, or nothing.
    ///   - drums: The file with only the drums, or nothing.
    public init(name: String, album: String?, midi: URL, audio: URL?, drums: URL?) {
        self.name = name
        self.album = album
        self.midi = midi
        self.audio = audio
        self.drums = drums
    }

    /// Finds the file for a part of the song, or nothing if the song does not have it.
    public func file(for part: SongPart) -> URL? {
        switch part {
        case .band:
            audio

        case .drums:
            drums

        case .score:
            midi
        }
    }
}
