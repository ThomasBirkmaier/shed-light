import PracticeCore

@testable import ShedLight

/// A studio without sound whose players get ready only when the test says so.
final class SlowStudio {
    /// Gets the sound ready.
    private(set) lazy var loader: SoundLoader = .init(
        open: { [weak self] session, _ in
            try await self?.open(session) ?? SilentPlayer(song: session.song) { 0 }
        },
        expect: { [weak self] in self?.expectCount += 1 },
        ready: { [weak self] in self?.readyCount += 1 },
        report: { [weak self] error in self?.errors.append(error) }
    )
    /// The time that the players see.
    let clock: TestClock = .init()
    /// The players of all songs so far.
    private(set) var players: [SilentPlayer] = []
    /// How often the drummer started a song without a sound.
    private(set) var expectCount: Int = 0
    /// How often a sound got ready.
    private(set) var readyCount: Int = 0
    /// The reasons why songs stayed silent.
    private(set) var errors: [any Error] = []
    /// The number of songs whose recordings are read, but whose players are not ready.
    private var waitingCount: Int = 0
    /// Tells whether the next player may get ready.
    private var isOpen: Bool = false

    /// Waits until the recordings of a song are read, and only its player is missing.
    func waitForRecordings() async throws {
        while waitingCount == 0 {
            try await Task.sleep(for: .milliseconds(1))
        }
    }

    /// Lets the sound get ready and waits until the song has it, or until that has failed.
    func finish() async throws {
        isOpen = true
        while loader.isLoading {
            try await Task.sleep(for: .milliseconds(1))
        }
        isOpen = false
    }

    /// Returns the player of a song as soon as the test lets it get ready.
    private func open(_ session: PracticeSession) async throws -> SilentPlayer {
        waitingCount += 1
        defer { waitingCount -= 1 }
        while !isOpen {
            try await Task.sleep(for: .milliseconds(1))
        }
        // The sleep can end just before the song gives way to another one.
        try Task.checkCancellation()
        let player: SilentPlayer = .init(song: session.song) { [clock] in clock.time }
        players.append(player)
        return player
    }
}
