import PracticeCore

@testable import ShedLight

/// Stands for the practice of a drummer.
final class TestStage: FolderStage {
    /// The songs that changed in the library, one entry for each piece of news.
    private(set) var changes: [Set<LibrarySong.ID>] = []
    /// What did not work although the drummer asked for it.
    private(set) var problems: [Problem] = []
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

    /// Tells whether somebody waits for the end of the song.
    var isAwaited: Bool { !waiting.isEmpty }
    /// What the drummer does as soon as the library has news.
    var whenRefreshed: () -> Void = {
        // The drummer goes on.
    }
    /// What the drummer does as soon as the library waits for the end of the song.
    var whenAwaited: () -> Void = {
        // The song plays on.
    }

    /// Those who wait for the end of the song.
    private var waiting: [CheckedContinuation<Void, Never>] = []

    func waitForPause() async {
        if isPlaying {
            whenAwaited()
        }
        if isPlaying {
            await withCheckedContinuation { waiter in waiting.append(waiter) }
        }
    }

    func refresh(_ songs: Set<LibrarySong.ID>, news _: String) {
        changes.append(songs)
        whenRefreshed()
    }

    func report(_ problem: Problem) {
        problems.append(problem)
    }
}
