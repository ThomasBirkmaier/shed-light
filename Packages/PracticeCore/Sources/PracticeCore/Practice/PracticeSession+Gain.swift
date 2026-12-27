extension PracticeSession {
    /// The gain in decibels with which the recordings of the song play now.
    public var gainDecibels: Double {
        record.chosenGain ?? (settings.matchesLoudness ? record.suggestedGain : nil) ?? SongGain.unchanged
    }

    /// Changes the gain of the song, or gives up the one that the drummer chose.
    mutating func setGain(_ decibels: Double?) -> PlaybackEffect {
        record.chosenGain = SongGain.supported(decibels)
        return .nothing
    }
}
