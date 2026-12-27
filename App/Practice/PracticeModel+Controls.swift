import PracticeCore

/// What the controls beside the pictures of the song do.
extension PracticeModel {
    /// Stops the song if it plays.
    func stop() {
        guard session.isPlaying else {
            return
        }
        // A finger that has moved the song to its end stops it, and another toggle would start it again.
        handle(.endScrub)
        if session.isPlaying {
            send(.togglePlayback)
        }
    }

    /// Changes one of the settings.
    func set<Value>(_ setting: WritableKeyPath<PracticeSettings, Value>, to value: Value) {
        var settings: PracticeSettings = session.settings
        settings[keyPath: setting] = value
        send(.setSettings(settings))
    }
}
