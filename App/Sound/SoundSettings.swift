/// How loud everything in the open song is, and what the click sounds like in every song.
struct SoundSettings: Equatable {
    /// The loudness of the click in a new installation.
    private static let usualClick: Double = 0.75

    /// The loudness of the band; at 1, it is that of its file.
    var band: SoundLevel = .init(value: 1)
    /// The loudness of the drums if they have a recording of their own; at 1, it is that of their file.
    var drums: SoundLevel = .init(value: 1)
    /// The loudness of the click.
    var click: SoundLevel = .init(value: Self.usualClick)
    /// The click on the first beat of a bar.
    var firstBeat: ClickVoice = .firstBeat
    /// The click on the other beats.
    var otherBeats: ClickVoice = .otherBeats
    /// When the click also counts between the beats.
    var offbeats: OffbeatClick = .whenSlow

    /// How loud each part of the open song is.
    var songLevels: SongLevels {
        get { SongLevels(band: band, drums: drums, click: click) }
        set {
            band = newValue.band
            drums = newValue.drums
            click = newValue.click
        }
    }
}
