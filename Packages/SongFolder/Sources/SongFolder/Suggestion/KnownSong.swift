public import struct Foundation.UUID

/// A song of the library as far as a file from the folder can show that it belongs to it.
public struct KnownSong: Sendable {
    /// The identity of the song.
    let id: UUID
    /// The names that the song has in the library and that its files had.
    let names: [String]
    /// The length of the recording in seconds, or nothing if nobody knows it.
    let duration: Double?
    /// Tells whether the song has a recording of the drums alone.
    let hasDrums: Bool

    /// Describes a song.
    ///
    /// - Parameters:
    ///   - id: The identity of the song.
    ///   - names: The names that the song has in the library and that its files had.
    ///   - duration: The length of the recording in seconds, or nothing if nobody knows it.
    ///   - hasDrums: Whether the song has a recording of the drums alone.
    public init(id: UUID, names: [String], duration: Double?, hasDrums: Bool) {
        self.id = id
        self.names = names
        self.duration = duration
        self.hasDrums = hasDrums
    }
}
