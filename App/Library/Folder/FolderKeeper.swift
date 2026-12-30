import Observation
import PracticeCore
import SongFolder

/// Keeps the library like the folder of the app and tells what waits there.
@Observable
final class FolderKeeper {
    /// Whether the app reaches the folder.
    enum State {
        /// iCloud Drive is off, so the folder does not exist.
        case missing
        /// The app knows what stands in the folder.
        case open
        /// The app has not seen the folder yet.
        case unknown
    }

    /// Whether the app reaches the folder.
    private(set) var state: State = .unknown
    /// The files that are not in the library, with the reasons.
    private(set) var waiting: [WaitingFile] = []
    /// The files that belong to no song for sure.
    private(set) var unplaced: [FolderFile] = []
    /// The files that the drummer can give to a song: those without one, and those that their song does not use.
    private(set) var choosable: [FolderFile] = []
    /// The most likely songs of these files.
    private(set) var suggestions: [SongChange] = []
    /// Why the last look did not bring everything into the library, or nothing if it did.
    private(set) var problem: String?

    /// Brings the files into the library.
    @ObservationIgnored private let intake: FolderIntake
    /// The last look into the folder.
    @ObservationIgnored private var lastLook: FolderLook?
    /// Tells whether the last look still has to be compared with the library.
    @ObservationIgnored private var isLookNew: Bool = false
    /// The work on the looks, or nothing while there is none.
    @ObservationIgnored private var work: Task<Void, Never>?

    /// Gets ready for a folder.
    ///
    /// - Parameter intake: Brings the files into the library.
    init(intake: FolderIntake) {
        self.intake = intake
    }

    /// Notes that iCloud Drive is off.
    func loseFolder() {
        state = .missing
        waiting = []
        unplaced = []
        choosable = []
        suggestions = []
    }

    /// Takes everything into the library that is new in the folder, as soon as no song plays.
    ///
    /// The work goes on by itself after this function has returned.
    ///
    /// - Parameter look: The content of the folder.
    func take(_ look: FolderLook) async {
        state = .open
        if lastLook == nil {
            intake.leaveLostDecisions(in: look)
        }
        lastLook = look
        isLookNew = true
        let plan: FolderPlan = intake.plan(for: look)
        show(plan)
        if work == nil {
            work = Task { await workThroughLooks() }
        }
        await look.source.fetch(plan.missing)
    }

    /// Waits until the library has everything from the looks so far.
    func finish() async {
        await work?.value
    }

    /// Takes the songs in the folder again that the drummer has deleted, and tries again to read damaged files.
    func takeAllSongs() async {
        await attempt { try intake.forgetMissingSongs() }
        if let lastLook: FolderLook {
            await take(lastLook)
        }
    }

    /// Leaves a song that the drummer has just deleted out until its files change again.
    ///
    /// Files that it took from another song go back to this one before they can change once more.
    func leaveOut(_ song: LibrarySong.ID) async {
        await attempt { try intake.leaveOut(song, in: lastLook) }
        if state == .open, let lastLook: FolderLook {
            await take(lastLook)
        }
    }

    /// Hands files to a song as the drummer decided, as soon as no song plays.
    ///
    /// - Parameter decision: The files with their parts and the song.
    func take(_ decision: SongChange) async {
        intake.decide(decision)
        if let lastLook: FolderLook {
            await take(lastLook)
        }
    }

    /// Finds the songs from the folder with keys that no drum map knows.
    func songsWithUnknownKeys() async -> [LibrarySong] { await intake.songsWithUnknownKeys() }

    /// Compares the newest look with the library until no newer one comes.
    private func workThroughLooks() async {
        while isLookNew {
            await intake.waitForPause()
            if let lastLook: FolderLook {
                isLookNew = false
                await work(through: lastLook)
            }
        }
        work = nil
    }

    /// Takes one change after the other, so that one that fails does not keep the others away.
    private func work(through look: FolderLook) async {
        problem = nil
        // What the app found in an older look does not know the files that have come since.
        intake.matches = []
        await attempt { try intake.saveUnsavedMemory() }
        await attempt { try await intake.follow(look) }
        await attempt { try await intake.followNames(in: look) }
        await attempt {
            // A new drum map must not come in before the app knows which songs have theirs from the folder.
            try await intake.noteDrumMaps(in: look)
            for map: FolderFile in intake.plan(for: look).drumMaps {
                await intake.waitForPause()
                await attempt { try await intake.take(drumMap: map, of: look) }
            }
        }
        var tried: Set<SongChange> = []
        while let change: SongChange = await nextChange(in: look, besides: tried) {
            tried.insert(change)
            await attempt { try await take(change, of: look) }
            // A decision that is done must not lead to a second song.
            intake.leaveDoneDecisions(in: look)
        }
        guard !isLookNew else {
            // The newer look comes next, and its files already stand on the screen.
            return
        }
        let plan: FolderPlan = intake.plan(for: look)
        show(plan)
        await attempt { try intake.leaveNeedlessFiles(in: plan, of: look) }
        await attempt { suggestions = try await intake.suggestions(for: look) { isLookNew } }
        // Listening takes long, so the drummer can have answered in the meantime.
        show(intake.plan(for: lastLook ?? look))
    }

    /// Takes a change, and gives up what the drummer decided about its files if it fails for good.
    private func take(_ change: SongChange, of look: FolderLook) async throws {
        do {
            try await intake.take(change, of: look)
        } catch let error where !(error is FolderError) {
            intake.giveUp(change.files.values, because: ErrorWords.text(for: error))
            throw error
        }
    }

    /// Shows which files are not in the library, and forgets the decisions that need nothing more.
    private func show(_ plan: FolderPlan) {
        intake.keep(plan.decisions)
        waiting = plan.waiting
        unplaced = plan.unplaced
        choosable = plan.choosable
        // A file that has changed or found its song needs another suggestion or none.
        suggestions.removeAll { suggestion in
            !suggestion.files.values.allSatisfy(plan.unplaced.contains) || !intake.knowsSong(of: suggestion)
        }
    }

    /// Waits until no song plays and finds the next change, or returns nothing if a newer look has to come first.
    ///
    /// Each change can lead to another plan for the rest. Listening takes long, so it comes after all changes that the
    /// names of the files tell.
    private func nextChange(in look: FolderLook, besides tried: Set<SongChange>) async -> SongChange? {
        for isListening: Bool in [false, true] {
            if isListening {
                await attempt { try await intake.listen(to: look) { isLookNew } }
            }
            await intake.waitForPause()
            if isLookNew {
                return nil
            }
            let changes: [SongChange] = intake.plan(for: look).changes
            if let change: SongChange = changes.first(where: { change in !tried.contains(change) }) {
                return change
            }
        }
        return nil
    }

    /// Does one step and keeps the reason if it fails.
    private func attempt(_ step: () async throws -> Void) async {
        do {
            try await step()
        } catch FolderError.changed {
            // The system tells about the new version, and the next look finds it.
        } catch {
            problem = ErrorWords.text(for: error)
        }
    }
}
