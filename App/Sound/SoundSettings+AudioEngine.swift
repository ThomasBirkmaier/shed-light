import AudioEngine

extension SoundSettings {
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

    /// Returns the loudness of everything in the terms of the engine.
    ///
    /// - Parameter songGain: How much louder the recordings of the open song play, in decibels.
    /// - Returns: The levels.
    func levels(songGain: Double) -> Levels {
        Levels(
            band: band.heard,
            drums: drums.heard,
            click: click.heard,
            songGainDecibels: songGain
        )
    }
}
