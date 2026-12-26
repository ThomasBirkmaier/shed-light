/// What the stage shows in one frame.
struct StageMoment {
    /// What plays, for the view of the song.
    let scene: NotesCamera.Scene
    /// Tells whether the song sounds, so that the notes light up.
    let isSounding: Bool
    /// What stands large behind the notes.
    let sign: StageSign
}
