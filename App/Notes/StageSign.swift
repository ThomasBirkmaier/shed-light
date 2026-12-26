/// What stands large behind the notes, because the notes are the button that starts and stops the song.
enum StageSign: Equatable {
    /// The beat of the count-in that sounds.
    case count(Int)
    /// Nothing, while the song plays.
    case nothing
    /// The sign that a tap starts the song.
    case start
}
