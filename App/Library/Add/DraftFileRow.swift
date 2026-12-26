import SongFolder
import SwiftUI

/// The line for one file of a song that waits: what it is for, its name, and a way to choose another one.
struct DraftFileRow: View {
    /// The songs that wait.
    let tray: ImportTray
    /// The song.
    let draft: ImportDraft
    /// What the file is for.
    let part: SongPart

    /// Tells whether the drummer chooses among the new recordings.
    @State private var isChoosing: Bool = false
    /// Tells whether the drummer looks for a file that is not among the new ones.
    @State private var isSearching: Bool = false

    /// The recordings that can take this place.
    private var others: [ImportFile] {
        part == .score
            ? [] : tray.recordings(for: draft).filter { file in file.url != draft.files.file(for: part) }
    }

    /// Tells whether the drummer can do without the new file.
    private var isRemovable: Bool { part != .score && draft.files.file(for: part) != nil }

    /// The words for a song without the new file.
    private var withoutTitle: String {
        draft.replaced?.files?.file(for: part) == nil ? "No file" : "Keep the file in the library"
    }

    var body: some View {
        let name: String? = draft.fileName(for: part)
        SongFileRow(title: draft.use(of: part), name: name, action: name == nil ? "Choose" : "Change") {
            isChoosing = isRemovable || !others.isEmpty
            isSearching = !isChoosing
        }
        .confirmationDialog(draft.use(of: part), isPresented: $isChoosing, titleVisibility: .visible) {
            ForEach(others, id: \.self) { file in
                Button(file.url.lastPathComponent.shownFileName) { choose(file) }
            }
            if isRemovable {
                Button(withoutTitle) { choose(nil) }
            }
            Button("Other file…") { isSearching = true }
        }
        .fileImporter(isPresented: $isSearching, allowedContentTypes: [part.type]) { result in
            if case .success(let file) = result {
                Task { await tray.add(file, as: part, for: draft) }
            }
        }
        .disabled(tray.isBusy)
    }

    /// Gives this place to another recording, or to none of the new ones.
    private func choose(_ file: ImportFile?) {
        guard let recording: RecordingPart = part.recording else {
            return
        }
        Task { await tray.choose(file, as: recording, for: draft) }
    }
}
