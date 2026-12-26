import AudioEngine

extension ClickVoice {
    /// The sound in the terms of the engine.
    var sound: ClickSound {
        let engineTimbre: ClickSound.Timbre =
            switch timbre {
            case .beep:
                .beep

            case .bell:
                .bell

            case .stick:
                .stick

            case .wood:
                .wood
            }
        return ClickSound(timbre: engineTimbre, pitchHertz: pitch, level: level)
    }
}
