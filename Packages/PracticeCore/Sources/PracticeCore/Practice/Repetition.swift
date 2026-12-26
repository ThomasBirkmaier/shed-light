/// What plays after the end of a whole song.
///
/// It changes nothing about a fill, marked bars or a section that repeats.
public enum Repetition: String, CaseIterable, Codable, Sendable {
    /// The next song of the list, and after the last one the first one again.
    case list

    /// The next song of the list, and nothing after the last one.
    case off

    /// The same song again.
    case song

    /// Returns the song that follows the end of the given one in a list, or nothing if the music is over.
    ///
    /// Only itself can follow a song that is not in the list.
    public func song(after song: LibrarySong.ID, in list: [LibrarySong.ID]) -> LibrarySong.ID? {
        guard let index: Int = list.firstIndex(of: song) else {
            return self == .song ? song : nil
        }
        return switch self {
        case .list:
            list[(index + 1) % list.count]

        case .off:
            list.dropFirst(index + 1).first

        case .song:
            song
        }
    }
}
