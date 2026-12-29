import PracticeCore

/// How one song follows the other.
extension AppModel {
    /// Tells whether the drummer has left the song alone since it was over, also without a finger that marks bars.
    private var isUntouched: Bool {
        guard let practice: PracticeModel else {
            return true
        }
        return !practice.session.isPlaying && practice.session.stage == .song && practice.preview == nil
    }

    /// Chooses what follows the end of a song.
    func setRepetition(_ repetition: Repetition) {
        settings.practice.repetition = repetition
        practice?.set(\.repetition, to: repetition)
    }

    /// Plays the song that follows the open one in its list, from its start, or lets the music be over.
    ///
    /// The open song stays if the drummer starts it or marks bars in it before the next one is ready. The next one does
    /// not start if something else took the sound meanwhile.
    func playNext() async {
        guard let song: LibrarySong.ID = settings.openSong, let list: OpenList = settings.openList else {
            return
        }
        let songs: [LibrarySong.ID] = shelf?.library.songs(of: list) ?? []
        guard let next: LibrarySong.ID = settings.practice.repetition.song(after: song, in: songs) else {
            return
        }
        if next != song {
            guard await load(next, if: { [self] in isUntouched }), !Task.isCancelled else {
                return
            }
        }
        practice?.send(.goTo(.zero))
        practice?.send(.togglePlayback)
    }
}
