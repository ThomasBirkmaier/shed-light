import PracticeCore

@testable import ShedLoop

/// Stands for the practice of a drummer.
final class TestStage: FolderStage {
    /// The songs that changed in the library, one entry for each piece of news.
    private(set) var changes: [Set<LibrarySong.ID>] = []
    /// Tells whether a song plays.
    var isPlaying: Bool = false {
        didSet {
            if !isPlaying {
                for waiter: CheckedContinuation<Void, Never> in waiting {
                    waiter.resume()
                }
                waiting = []
            }
        }
    }

    /// Those who wait for the end of the song.
    private var waiting: [CheckedContinuation<Void, Never>] = []

    func waitForPause() async {
        if isPlaying {
            await withCheckedContinuation { waiter in waiting.append(waiter) }
        }
    }

    func refresh(_ songs: Set<LibrarySong.ID>, news _: String) {
        changes.append(songs)
    }
}
