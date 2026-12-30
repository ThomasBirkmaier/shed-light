import PracticeCore
import SongFolder

/// Everything from which a plan for the folder follows, so that the same question needs no second plan.
struct FolderQuestion: Equatable {
    /// All files in the folder.
    let files: [FolderFile]
    /// What the library took, and what the drummer decided about files that the app cannot place for sure.
    let memory: FolderMemory
    /// The songs of the library.
    let songs: Set<LibrarySong.ID>
    /// The songs that the app found by listening.
    let matches: [SongChange]

    /// Finds out what the library should take, also from files that have moved.
    func answer() -> FolderPlan {
        var followed: FolderMemory = memory
        _ = followed.follow(files, for: songs)
        return FolderPlan(
            files,
            memory: followed,
            songs: songs,
            decisions: memory.decisions,
            matches: matches
        )
    }
}
