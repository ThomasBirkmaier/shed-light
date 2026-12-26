/// What a finger does in the picture of a gesture.
enum GestureMotif {
    /// It moves the notes to the side.
    case dragNotes
    /// It moves the small picture of the song to the side.
    case dragSong
    /// It pulls the bar for the tempo.
    case dragTempo
    /// It draws a line above the notes.
    case markBars
    /// It taps the notes.
    case tapNotes
    /// It taps a section on the small picture of the song.
    case tapSection
}
