/// Makes songs of files whose names do not fit.
extension SongChange {
    /// Makes a song of files whatever their names say.
    init(newSongOf files: [SongPart: FolderFile]) {
        self.init(
            song: nil,
            name: (files[.band] ?? files[.drums] ?? files[.score])?.importFile.songTitle ?? "",
            album: (files[.score] ?? files.values.first)?.place.album,
            files: files
        )
    }
}
