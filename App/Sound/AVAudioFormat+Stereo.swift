import AVFAudio

extension AVAudioFormat {
    /// The number of ears.
    nonisolated private static let channels: AVAudioChannelCount = 2

    /// The format of the engine: a stream of its own for each ear.
    nonisolated static var stereo: AVAudioFormat? {
        AVAudioFormat(standardFormatWithSampleRate: Recording.sampleRate, channels: channels)
    }
}
