import PracticeCore

/// How one song follows the other.
extension AppModel {
    /// Chooses what follows the end of a song.
    func setRepetition(_ repetition: Repetition) {
        settings.practice.repetition = repetition
        practice?.set(\.repetition, to: repetition)
    }

    /// Plays the song that follows the open one in its list, from its start, or lets the music be over.
    func playNext() async {
        guard let song: LibrarySong.ID = settings.openSong, let list: OpenList = settings.openList else {
            return
        }
        let songs: [LibrarySong.ID] = shelf?.library.songs(of: list) ?? []
        guard let next: LibrarySong.ID = settings.practice.repetition.song(after: song, in: songs) else {
            return
        }
        if next != song {
            guard await load(next) else {
                return
            }
        }
        practice?.send(.setStage(.song))
        practice?.send(.startOver)
    }
}
