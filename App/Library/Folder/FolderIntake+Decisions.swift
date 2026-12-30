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
    ///
    /// It is also there after the next start, because the drummer is not asked about these files again.
    func decide(_ decision: SongChange) {
        let others: [SongChange] = decisions.filter { other in !decision.excludes(other) }
        keep(others + [decision.chosen(at: .now)])
    }

    /// Forgets the decisions that need nothing more, because the library has the files or the song is gone.
    func leaveDoneDecisions(in look: FolderLook) {
        keep(plan(for: look).decisions)
    }

    /// Forgets the decisions about files that are gone since the last start.
    ///
    /// A file that gets the name later can be another one, and the song must not take it without a question.
    func leaveLostDecisions(in look: FolderLook) {
        let places: Set<FilePlace> = .init(look.files.map(\.place))
        keep(decisions.filter { decision in decision.files.values.map(\.place).allSatisfy(places.contains) })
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
                keep(decisions.filter { other in other != decision })
                stage?.report(
                    Problem(title: "ShedLight could not add “\(file.place.fileName)”", message: reason)
                )
            }
        }
    }
}
