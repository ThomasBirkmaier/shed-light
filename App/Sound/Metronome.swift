import Foundation

/// Makes a steady click and knows when it sounds.
///
/// Every time is a number of seconds on the clock of the display.
protocol Metronome: AnyObject {
    /// The time between two clicks in seconds.
    var beatDuration: TimeInterval { get }

    /// Starts the click and tells whether that worked.
    func start() -> Bool

    /// Stops the click.
    func stop()

    /// Tells how many beats after the first click a time is, as far as the system knows the way of the sound.
    ///
    /// - Returns: The number of beats, or nothing as long as nothing sounds.
    func beats(at time: TimeInterval) -> Double?
}
