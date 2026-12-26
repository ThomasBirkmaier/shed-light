/// What the cover of a song, an album or a playlist shows.
struct CoverArt {
    /// The disc, or nothing until the app has read the song.
    let cover: SongCover?
    /// The colors.
    let look: CoverLook
}
