import PracticeCore
import SongFolder

/// Gets the sound of a song ready while its notes are on the screen already, because reading recordings takes long.
final class SoundLoader {
    /// The words for a drummer who has started a song and does not hear it yet.
    static let hint: String = "Loading the sound"

    /// How long a drummer waits for the sound without a word, in seconds.
    private static let patience: Double = 0.5

    /// Hands a song with its recordings to the engine and returns the player of the song.
    private let open: (PracticeSession, SongRecordings) async throws -> any Player
    /// Hears that the drummer has started a song before its sound is ready.
    private let expect: () -> Void
    /// Hears that the sound of a song is ready.
    private let ready: () -> Void
    /// Takes the reason why a song stays silent.
    private let report: (any Error) -> Void

    /// The last sound that was asked for, or nothing before the first one.
    private var loading: Task<Void, Never>?
    /// Tells whether the last sound that was asked for is still on its way.
    private(set) var isLoading: Bool = false

    /// Prepares the work.
    ///
    /// - Parameters:
    ///   - open: Hands a song with its recordings to the engine and returns the player of the song.
    ///   - expect: Hears that the drummer has started a song before its sound is ready.
    ///   - ready: Hears that the sound of a song is ready.
    ///   - report: Takes the reason why a song stays silent.
    init(
        open: @escaping (PracticeSession, SongRecordings) async throws -> any Player,
        expect: @escaping () -> Void,
        ready: @escaping () -> Void,
        report: @escaping (any Error) -> Void
    ) {
        self.open = open
        self.expect = expect
        self.ready = ready
        self.report = report
    }

    /// Gets the sound of a song ready in place of any other one, and plays the song if the drummer has started it.
    ///
    /// If that does not work, the song stops, and its next start tries it again.
    ///
    /// - Parameters:
    ///   - files: The files of the song, or nothing for a song without a recording.
    ///   - practice: What the screens show of the song.
    func load(_ files: SongFiles?, for practice: PracticeModel) {
        cancel()
        practice.soundMissing = { [weak self, weak practice] in
            guard let self, let practice: PracticeModel else {
                return
            }
            expect()
            if !isLoading {
                load(files, for: practice)
            }
            explain(to: practice)
        }
        isLoading = true
        let last: Task<Void, Never>? = loading
        loading = Task {
            // The recordings of two songs would take too much memory.
            await last?.value
            do {
                try Task.checkCancellation()
                try await give(files, to: practice)
                isLoading = false
                ready()
            } catch _ where Task.isCancelled {
                // Another song is open by now, and nobody misses the sound of this one.
            } catch {
                // The song stands still first, because a started one would ask for its sound again.
                practice.stop()
                isLoading = false
                report(error)
            }
            if practice.news == Self.hint {
                practice.news = nil
            }
        }
    }

    /// Gives up the sound that is on its way, because its song gets other files or another one takes its place.
    func cancel() {
        loading?.cancel()
        isLoading = false
    }

    /// Reads the recordings of a song and hands them over.
    private func give(_ files: SongFiles?, to practice: PracticeModel) async throws {
        let recordings: SongRecordings =
            if let files: SongFiles { try await .read(from: files) } else { .silence }
        try Task.checkCancellation()
        practice.learn { session in session.setRecordingDuration(recordings.duration) }
        let session: PracticeSession = practice.session
        // Both take their time, and the recordings can be other ones than last time.
        async let gain: Double = recordings.suggestedGain()
        let player: any Player = try await open(session, recordings)
        let suggestedGain: Double = try await gain
        try Task.checkCancellation()
        practice.learn { session in session.suggestGain(suggestedGain) }
        practice.take(player, readyFor: session)
    }

    /// Tells the drummer after a while why the song does not play yet.
    private func explain(to practice: PracticeModel) {
        Task { [weak practice] in
            try? await Task.sleep(for: .seconds(Self.patience))
            if let practice: PracticeModel, !practice.hasSound, practice.session.isPlaying {
                practice.news = Self.hint
            }
        }
    }
}
