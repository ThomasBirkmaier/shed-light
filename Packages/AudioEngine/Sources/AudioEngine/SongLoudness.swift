internal import AudioCore

/// Measures how loud a song is.
public enum SongLoudness: Sendable {
    /// Suggests the gain in decibels that makes a song as loud as every other one: -16 LUFS, measured
    /// as in ITU-R BS.1770 on the sum of both recordings.
    ///
    /// The recordings have the same form as for `Engine.load`. No sample gets louder than 1 dB below
    /// full scale, so a quiet song with single loud peaks can stay quieter. For a song without a
    /// sound, the gain is 0. The measurement takes about half a second for a song of some minutes, so
    /// call it away from the main thread.
    public static func suggestedGain(
        sampleRate: Double,
        bandLeft: UnsafeBufferPointer<Float>,
        bandRight: UnsafeBufferPointer<Float>,
        drumsLeft: UnsafeBufferPointer<Float> = unsafe UnsafeBufferPointer(start: nil, count: 0),
        drumsRight: UnsafeBufferPointer<Float> = unsafe UnsafeBufferPointer(start: nil, count: 0)
    ) throws(EngineError) -> Double {
        var band = try unsafe Engine.recording(left: bandLeft, right: bandRight)
        var drums = try unsafe Engine.recording(left: drumsLeft, right: drumsRight)
        var decibels = 0.0
        try Engine.check(unsafe sl_suggest_song_gain(&band, &drums, sampleRate, &decibels))
        return decibels
    }
}
