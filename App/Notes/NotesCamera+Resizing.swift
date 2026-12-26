extension NotesCamera {
    /// A change of the size of the notes by the fingers of the drummer.
    struct Resizing {
        /// The part of the song that the stage showed before.
        let oldWindow: Range<Double>
        /// How many times larger than usual the drummer wanted the notes before.
        let oldZoom: Double
        /// The place of the stick on the stage, as a share of the room for the notes.
        let share: Double
        /// The part of the song that the stage would show if the song had no ends.
        ///
        /// It makes the way back lead exactly to where the change started.
        var part: Range<Double>
        /// The start of what the stage shows of this part.
        var shownStart: Double
    }
}
