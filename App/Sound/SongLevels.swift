/// How loud each part of a song is, which the drummer sets for every song.
struct SongLevels: Codable, Equatable {
    /// The loudness of the band.
    var band: SoundLevel
    /// The loudness of the drums if they have a recording of their own.
    var drums: SoundLevel
    /// The loudness of the click.
    var click: SoundLevel

    /// The same levels with nothing mute.
    var sounding: Self {
        Self(
            band: SoundLevel(value: band.value),
            drums: SoundLevel(value: drums.value),
            click: SoundLevel(value: click.value)
        )
    }
}
