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

    /// Takes the gain in decibels that the recordings call for, or that it is not known.
    ///
    /// The app may measure it only after it opened the song. A gain that the drummer chose still holds.
    public mutating func suggestGain(_ decibels: Double?) { record.suggestGain(decibels) }
}
