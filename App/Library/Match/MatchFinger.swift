import CoreFoundation

/// What the finger on the picture of the notes and their recording does; every place and every direction has one job.
enum MatchFinger {
    /// It has not moved far enough to tell its job.
    case rests(start: CGPoint)
    /// It moves the song from a moment on, given in seconds; the way counts from a distance to the left edge.
    case scrubs(second: Double, x: Double)
    /// It shifts the notes against the recording by a time in milliseconds; the way counts from a distance to the left
    /// edge.
    case shifts(milliseconds: Int, x: Double)
    /// It makes the picture larger or smaller than it was; the way counts from a distance to the upper edge.
    case zooms(scale: Double, y: Double)
}
