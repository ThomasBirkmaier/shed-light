/// Which hits of a song the stage shows.
public enum Visibility: Sendable {
    /// Every hit.
    case all
    /// No hits and no captions, only the beats.
    case beats
    /// Only the hits in bars with a fill; the other bars show their captions.
    case fills
    /// No hits, only the captions of the bars.
    case order

    /// Whether the stage shows the hits of a bar.
    func showsNotes(of measure: Measure, in song: NotedSong) -> Bool {
        switch self {
        case .all:
            true

        case .fills:
            song.hasFill(in: measure)

        case .beats, .order:
            false
        }
    }

    /// Whether the stage shows the caption of a bar in place of its hits.
    func showsCaption(of measure: Measure, in song: NotedSong) -> Bool {
        self != .beats && !showsNotes(of: measure, in: song)
    }
}
