import PracticeCore

/// What the controls beside the pictures of the song do.
extension PracticeModel {
    /// Remembers whether a finger lies on a picture of the song.
    func setTouched(_ picture: TouchedPicture, _ isTouched: Bool) {
        if isTouched {
            touchedPictures.insert(picture)
        } else {
            touchedPictures.remove(picture)
        }
    }

    /// Starts the song where it stopped, or stops it; where nothing is left to play, it starts from the beginning.
    func togglePlayback() {
        handle(.endScrub)
        let isAtEnd: Bool = !session.isPlaying && session.song.isOver(at: session.position)
        send(isAtEnd ? .startOver : .togglePlayback)
    }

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
