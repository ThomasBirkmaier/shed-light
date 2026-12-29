import PracticeCore

/// What happens to songs that wait for a new version while the library changes.
extension SongShelf {
    /// Tells whether a song in the library got other files after the app read a new version of it.
    ///
    /// The new version can have only some of the files, so what the app found out about it holds only with the others.
    func isOutdated(_ draft: ImportDraft) -> Bool {
        guard draft.reading != nil, let known: EarlierVersion = draft.replaced, library.song(known.id) != nil
        else {
            return false
        }
        return known.fileChanges != fileChanges[known.id] ?? 0
    }

    /// Tells a new version of a song which files the song has now; the app has to read it again afterwards.
    func renew(_ draft: ImportDraft) {
        if let current: EarlierVersion = draft.replaced.flatMap({ known in earlierVersion(of: known.id) }) {
            draft.follow(current)
        }
    }
}
