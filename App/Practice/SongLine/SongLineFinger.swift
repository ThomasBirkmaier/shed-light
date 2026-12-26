/// What a finger on the line of the song does.
enum SongLineFinger {
    /// It moves the line to the side.
    case moves(StageFinger.Moving)
    /// It has not moved yet, so it taps the section at its place when it leaves.
    case rests(StageFinger.Resting)
}
