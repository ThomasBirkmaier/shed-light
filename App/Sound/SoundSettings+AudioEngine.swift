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

    /// The loudness of the steady click of a measurement, which sounds alone and also if the drummer hears no click.
    var measurementLevels: Levels { Levels(band: 0, drums: 0, click: audible.click.value) }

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
