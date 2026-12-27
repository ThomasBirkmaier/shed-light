import PracticeCore
import SongFolder
import SwiftUI

/// The files in iCloud Drive that belong to no song for sure, with the most likely song of each.
struct UnplacedFiles: View {
    /// Knows the files.
    let keeper: FolderKeeper
    /// The songs of the drummer.
    let library: Library
    /// Shows a page of the library.
    let open: (LibraryPage) -> Void

    /// The files without a likely song.
    private var strangers: [FolderFile] {
        let suggested: Set<FolderFile> = .init(keeper.suggestions.flatMap(\.files.values))
        return keeper.unplaced.filter { file in !suggested.contains(file) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            LibraryHeading(title: "Files without a song")
            ForEach(keeper.suggestions, id: \.self) { suggestion in
                UnplacedFileRow(
                    title: suggestion.fileNames,
                    detail: suggestion.question(in: library)
                ) {
                    choose(among: suggestion.files.values)
                } accept: {
                    Task { await keeper.take(suggestion) }
                }
            }
            ForEach(strangers, id: \.place) { file in
                UnplacedFileRow(
                    title: file.place.fileName,
                    detail: note(for: file),
                    choose: { open(.folder(file.place)) },
                    accept: nil
                )
            }
        }
    }

    /// Says what the drummer can do with a file that has no likely song.
    private func note(for file: FolderFile) -> String {
        guard library.songs.isEmpty, keeper.partners(of: file).isEmpty else {
            return "Choose a song"
        }
        return file.kind == .midi ? "Needs a recording" : "Needs a MIDI file"
    }

    /// Lets the drummer choose the song of the first of some files.
    private func choose(among files: some Sequence<FolderFile>) {
        if let first: FolderFile = files.min(by: { first, second in first.place.path < second.place.path }) {
            open(.folder(first.place))
        }
    }
}
