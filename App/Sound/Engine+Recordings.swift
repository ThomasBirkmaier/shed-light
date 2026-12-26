import AudioEngine

nonisolated extension Engine {
    /// Stops and takes another song with the recordings that it has.
    ///
    /// The engine copies the samples, so call it away from the main thread, and let go of the recordings afterwards.
    func load(_ song: AudioEngine.Song, recordings: SongRecordings) throws {
        try unsafe recordings.band.withSamples { bandLeft, bandRight in
            try unsafe recordings.drums.withSamples { drumsLeft, drumsRight in
                try unsafe load(
                    song,
                    bandLeft: bandLeft,
                    bandRight: bandRight,
                    drumsLeft: drumsLeft,
                    drumsRight: drumsRight
                )
            }
        }
    }
}
