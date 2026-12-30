import PracticeCore
import SongFolder

/// What the app heard in the recordings whose names do not say which song they belong to.
///
/// It only saves time: if it is missing, the app listens again.
struct FolderHearing: Codable {
    /// Everything besides the files themselves that decides what the app hears.
    struct Basis: Codable, Equatable {
        /// The number of the build, because another one can hear more, or nothing if the app names none.
        let build: String?
        /// The drum map of all songs.
        let drumMap: DrumMap
        /// The versions of the drum maps in the folder.
        let folderMaps: [FilePlace: FileVersion]
    }

    /// The basis on which the app listened, or nothing if it has not listened yet.
    private(set) var basis: Basis?
    /// What the app heard in each recording.
    private(set) var facts: [Comparison: RecordingFacts] = [:]
    /// What the recordings of a song have in common if their names do not say what each one holds.
    private(set) var groups: [SongGroup: HeardRecordings] = [:]

    /// Forgets everything that the app heard on another basis.
    mutating func rest(on basis: Basis) {
        if self.basis != basis {
            self = Self()
            self.basis = basis
        }
    }

    /// Notes what the app heard in a recording, in the place of what it heard there before.
    mutating func note(_ heard: RecordingFacts, in comparison: Comparison) {
        facts = facts.filter { other, _ in other.recording != comparison.recording }
        facts[comparison] = heard
    }

    /// Notes what the recordings of a song have in common, in the place of what the app heard before.
    mutating func note(_ heard: HeardRecordings, in group: SongGroup) {
        groups = groups.filter { other, _ in other.score.place != group.score.place }
        groups[group] = heard
    }

    /// Forgets the recordings that are gone, have changed or have found their song.
    ///
    /// - Parameter files: The files that belong to no song.
    /// - Returns: Whether it has forgotten something.
    mutating func forgetFiles(besides files: [FolderFile]) -> Bool {
        let known: Set<FolderFile> = .init(files)
        let count: Int = facts.count + groups.count
        facts = facts.filter { comparison, _ in known.contains(comparison.recording) }
        groups = groups.filter { group, _ in group.files.allSatisfy(known.contains) }
        return facts.count + groups.count < count
    }
}
