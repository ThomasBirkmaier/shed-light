import PracticeCore

extension Player {
    /// Takes the place of the notes in the recordings after it may have changed.
    ///
    /// - Parameters:
    ///   - session: The state of practicing.
    ///   - old: The song before.
    func follow(_ session: PracticeSession, after old: Song) {
        let song: Song = session.song
        if song.placement.leadIn != old.placement.leadIn {
            replaceSong(with: song, click: song.clickGrid(announcing: session.settings.announcement))
        } else if song.placement.audioOffset != old.placement.audioOffset {
            setOffset(song.placement.audioOffset)
        }
    }
}
