import AudioEngine

extension SoundSettings {
    /// The loudness of everything in the terms of the engine.
    var levels: Levels { Levels(band: band, drums: drums, click: click) }

    /// When the click also counts between the beats, in the terms of the engine.
    var between: ClickTrack.Between {
        switch offbeats {
        case .always:
            .always

        case .never:
            .off

        case .whenSlow:
            .whenSlow
        }
    }
}
