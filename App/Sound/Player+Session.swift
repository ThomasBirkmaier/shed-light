import PracticeCore

extension Player {
    /// Takes over what the drummer changed besides the rounds: where the notes lie in the recordings, how loud these
    /// are, and what the click announces.
    ///
    /// - Parameters:
    ///   - session: The state of practicing.
    ///   - old: The state before the change.
    func follow(_ session: PracticeSession, after old: PracticeSession) {
        let song: Song = session.song
        let oldPlacement: SongPlacement = old.song.placement
        if song.placement.leadIn != oldPlacement.leadIn {
            replaceSong(with: song, click: song.clickGrid(announcing: session.settings.announcement))
        } else if song.placement.audioOffset != oldPlacement.audioOffset {
            setOffset(song.placement.audioOffset)
        }
        if session.gainDecibels != old.gainDecibels {
            setGain(session.gainDecibels)
        }
        if session.settings.announcement != old.settings.announcement {
            setClick(song.clickGrid(announcing: session.settings.announcement))
        }
    }

    /// Does what a change of the session asks for.
    ///
    /// - Parameters:
    ///   - effect: What the change asks for.
    ///   - session: The state of practicing after the change.
    func perform(_ effect: PlaybackEffect, of session: PracticeSession) {
        switch effect {
        case .move:
            move(to: session.round, next: session.nextRound)

        case .nothing:
            break

        case .restart:
            play(session.round)

        case .stop:
            stop()

        case .update:
            update(session.round)
        }
        if session.isPlaying {
            setNextRound(session.nextRound)
        }
    }
}
