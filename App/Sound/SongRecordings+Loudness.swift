import AudioEngine

nonisolated extension SongRecordings {
    /// Measures the gain in decibels with which the song is as loud as other songs.
    ///
    /// - Returns: The gain; 0 for a song without a sound.
    /// - Throws: The error of an engine that cannot measure the recordings.
    @concurrent
    func suggestedGain() async throws -> Double {
        try unsafe band.withSamples { bandLeft, bandRight in
            try unsafe drums.withSamples { drumsLeft, drumsRight in
                try unsafe SongLoudness.suggestedGain(
                    sampleRate: Recording.sampleRate,
                    bandLeft: bandLeft,
                    bandRight: bandRight,
                    drumsLeft: drumsLeft,
                    drumsRight: drumsRight
                )
            }
        }
    }
}
