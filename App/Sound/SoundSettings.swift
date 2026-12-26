/// How loud everything is and what the click sounds like; the settings hold for every song.
struct SoundSettings: Equatable {
    /// The loudness of the band from 0 to 1, which is that of its file.
    var band: Double = 1
    /// The loudness of the click from 0 to 1.
    var click: Double = 0.75
    /// The click on the first beat of a bar.
    var firstBeat: ClickVoice = .firstBeat
    /// The click on the other beats.
    var otherBeats: ClickVoice = .otherBeats
    /// When the click also counts between the beats.
    var offbeats: OffbeatClick = .whenSlow
}
