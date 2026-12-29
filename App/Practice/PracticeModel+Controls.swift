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

    /// Stops the song if it plays, at the place to which a finger moved it.
    func stop() {
        // A finger that has moved the song to its end stops it, and another toggle would start it again. If the song
        // stands still, only this keeps its new place, because another song may come now.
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
