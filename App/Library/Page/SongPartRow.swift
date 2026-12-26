import PracticeCore
import SongFolder
import SwiftUI

/// The line for one file of a song in the library, which lets the drummer choose a new version of it.
struct SongPartRow: View {
    /// The state of the app.
    let app: AppModel
    /// The song.
    let song: LibrarySong.ID
    /// What the file is for.
    let part: SongPart
    /// The files of the song.
    let files: SongFiles

    /// Tells whether the drummer chooses a file.
    @State private var isChoosing: Bool = false

    var body: some View {
        let name: String? = files.fileName(for: part)
        SongFileRow(
            title: files.use(of: part),
            name: name,
            action: name == nil ? "Add" : "Replace"
        ) { isChoosing = true }
        .fileImporter(isPresented: $isChoosing, allowedContentTypes: [part.type]) { result in
            if case .success(let file) = result {
                Task { await app.openTray(replacing: song)?.add([file], as: part.recording) }
            }
        }
    }
}
