import AVFAudio
import AudioEngine

extension Engine {
    /// The longest time in seconds by which the ear can be ahead of the start of the newest piece of sound.
    ///
    /// It has room for the longest piece that a device asks for, and for a delay below zero that the drummer has set.
    private static let longestLead: TimeInterval = 0.2

    /// Finds the frame of the sound that reaches the ear at a time.
    ///
    /// While the device asks for no sound, such as during a change of headphones, the ear waits for the next piece.
    ///
    /// - Parameters:
    ///   - time: The time in seconds on the clock of the display.
    ///   - delay: How long the sound needs to the ear, in seconds.
    /// - Returns: The number of the frame, counted from the start of the engine.
    func frame(heardAt time: TimeInterval, delay: TimeInterval) -> Double {
        let clock: Clock = clock
        let distance: TimeInterval = time - AVAudioTime.seconds(forHostTime: clock.hostTime) - delay
        return max(Double(clock.frame) + min(distance, Self.longestLead) * Recording.sampleRate, 0)
    }
}
