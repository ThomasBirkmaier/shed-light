import Foundation

/// What a frame of the notes showed.
struct StageReport {
    /// The view of the song.
    let camera: NotesCamera
    /// The distance of the stick from the left edge of the screen while the notes flow below it, in points.
    let stick: Double
    /// The time on the clock of the display at which the frame appears.
    let time: TimeInterval
    /// The time between two frames in seconds.
    let interval: TimeInterval
    /// Tells whether the song sounds.
    let isSounding: Bool
}
