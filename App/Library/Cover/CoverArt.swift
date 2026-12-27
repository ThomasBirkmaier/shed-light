/// What the cover of a song, an album or a playlist shows.
struct CoverArt {
    /// The picture, or nothing if there is none; then the disc stands on the cover.
    let picture: CoverPicture?
    /// The disc, or nothing until the app has read the song.
    let cover: SongCover?
    /// The colors.
    let look: CoverLook
}
