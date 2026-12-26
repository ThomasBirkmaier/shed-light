import AudioEngine

extension SoundSettings {
    /// The loudness of everything in the terms of the engine.
    var levels: Levels { Levels(band: band.heard, drums: drums.heard, click: click.heard) }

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
