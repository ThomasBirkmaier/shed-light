import Foundation
import PracticeCore
import SongFolder

/// Follows what the drummer decides about files that the app cannot place for sure.
extension FolderIntake {
    /// Tells whether the library has the song that gets the files, which a new song does not need.
    func knowsSong(of change: SongChange) -> Bool {
        change.song.map { song in shelf.library.song(song) != nil } ?? true
    }

    /// Keeps a decision until the library has the files, and forgets those that contradict it.
    func decide(_ decision: SongChange) {
        decisions.removeAll(where: decision.excludes)
        decisions.append(decision.chosen(at: .now))
    }

    /// Forgets the decisions that need nothing more, because the library has the files or the song is gone.
    func leaveDoneDecisions(in look: FolderLook) {
        decisions = plan(for: look).decisions
    }

    /// Gives up the decisions about files that cannot come into the library, and tells the drummer, who waits for them.
    ///
    /// - Parameters:
    ///   - files: The files.
    ///   - reason: What went wrong.
    func giveUp(_ files: some Collection<FolderFile>, because reason: String) {
        for decision: SongChange in decisions {
            let vain: [FolderFile] = decision.files.values.filter { file in
                files.contains { other in other.place == file.place }
            }
            if let file: FolderFile = vain.first {
                decisions.removeAll { other in other == decision }
                stage?.report(
                    Problem(title: "ShedLight could not take “\(file.place.fileName)”", message: reason)
                )
            }
        }
    }
}
