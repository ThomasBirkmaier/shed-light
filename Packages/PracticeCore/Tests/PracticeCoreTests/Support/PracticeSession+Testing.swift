@testable import PracticeCore

extension PracticeSession {
    /// Starts to practise a song for the first time.
    static func new(_ song: Song) -> Self { .new(song, settings: .standard) }

    /// Starts to practise a song for the first time with the given settings.
    static func new(_ song: Song, settings: PracticeSettings) -> Self {
        Self(song: song, record: .new, settings: settings)
    }

    /// Starts to practise a song for the first time, at the place that its MIDI file has in the recording.
    static func placed(_ song: Song) -> Self {
        var record = SongRecord.new
        record.placement = song.placement
        return Self(song: song, record: record, settings: .standard)
    }

    /// Handles some actions one after the other and returns what the player must do after the last one.
    @discardableResult
    mutating func perform(_ actions: PracticeAction...) -> PlaybackEffect {
        actions.reduce(.nothing) { _, action in handle(action) }
    }

    /// Returns the session after some actions.
    func after(_ actions: PracticeAction...) -> Self {
        actions.reduce(into: self) { session, action in _ = session.handle(action) }
    }
}

extension PracticeSettings {
    /// Returns the standard settings after a change.
    static func changed(_ change: (inout Self) -> Void) -> Self {
        var settings = Self.standard
        change(&settings)
        return settings
    }
}
