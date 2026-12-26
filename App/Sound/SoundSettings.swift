/// How loud everything is and what the click sounds like; the settings hold for every song.
struct SoundSettings: Codable, Equatable {
    /// The loudness of the band from 0 to 1.
    var band: Double = 0.55
    /// The loudness of the drums from 0 to 1.
    var drums: Double = 0.8
    /// The loudness of the click from 0 to 1.
    var click: Double = 0.75
    /// The click on the first beat of a bar.
    var firstBeat: ClickVoice = .firstBeat
    /// The click on the other beats.
    var otherBeats: ClickVoice = .otherBeats
    /// When the click also counts between the beats.
    var offbeats: OffbeatClick = .whenSlow
}
