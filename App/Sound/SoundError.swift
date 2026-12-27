/// Why the app cannot play a song.
enum SoundError: Error {
    /// The file of the band holds nothing that the app can play.
    case emptyRecording

    /// The device offers no way to play sound.
    case noOutput

    /// The system cannot read an audio file, for the reason with this number.
    case unreadableRecording(Int32)
}
