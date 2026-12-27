import PracticeCore

extension SongPlacement {
    /// Tells whether only the drummer can say whether the notes lie right.
    var needsCheck: Bool { source == .unsure || source == .notFound }
}
