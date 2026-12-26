import AVFAudio
import AudioEngine

extension Engine {
    /// Finds the frame of the sound that reaches the ear at a time.
    ///
    /// - Parameters:
    ///   - time: The time in seconds on the clock of the display.
    ///   - delay: How long the sound needs to the ear, in seconds.
    /// - Returns: The number of the frame, counted from the start of the engine.
    func frame(heardAt time: TimeInterval, delay: TimeInterval) -> Double {
        let clock: Clock = clock
        let distance: TimeInterval = time - AVAudioTime.seconds(forHostTime: clock.hostTime) - delay
        return max(Double(clock.frame) + distance * Recording.sampleRate, 0)
    }
}
