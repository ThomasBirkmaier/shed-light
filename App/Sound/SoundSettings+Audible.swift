extension SoundSettings {
    /// The same settings with everything to hear, for a drummer who checks whether the click fits the recording.
    ///
    /// A part that the drummer has turned down to nothing gets its usual loudness.
    var audible: Self {
        let usual: Self = .init()
        var result: Self = self
        for part: WritableKeyPath<Self, SoundLevel> in [\Self.band, \Self.drums, \Self.click] {
            result[keyPath: part].isMuted = false
            if result[keyPath: part].value == 0 {
                result[keyPath: part].value = usual[keyPath: part].value
            }
        }
        return result
    }
}
