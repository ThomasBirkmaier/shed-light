import PracticeCore

extension Player {
    /// Takes over what the drummer changed about the recordings: where the notes lie in them, and how loud they are.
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
    }
}
