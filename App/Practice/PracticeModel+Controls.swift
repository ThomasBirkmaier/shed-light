import PracticeCore

/// What the controls beside the pictures of the song do.
extension PracticeModel {
    /// Stops the song if it plays.
    func stop() {
        if session.isPlaying {
            send(.togglePlayback)
        }
    }

    /// Lets the loop rest that rested in the last version of the song, as far as the new one has it.
    ///
    /// - Parameter old: The practice of the last version.
    func keepRestingLoop(of old: PracticeModel) {
        if let action: PracticeAction = old.restingLoop?.action, session.stage == .song {
            var looped: PracticeSession = old.session
            _ = looped.handle(action)
            restingLoop = RestingLoop(session.resumed(from: looped))
        }
    }

    /// Changes one of the settings.
    func set<Value>(_ setting: WritableKeyPath<PracticeSettings, Value>, to value: Value) {
        var settings: PracticeSettings = session.settings
        settings[keyPath: setting] = value
        send(.setSettings(settings))
    }
}
