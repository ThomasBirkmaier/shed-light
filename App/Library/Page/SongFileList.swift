import PracticeCore
import SongFolder
import SwiftUI

/// The files of a song: what each is for, its name, and a way to replace or to add it.
struct SongFileList: View {
    /// The state of the app.
    let app: AppModel
    /// The song.
    let song: LibrarySong

    var body: some View {
        VStack(spacing: 0) {
            if let present: SongFiles = try? app.shelf?.files(of: song.id) {
                ForEach(SongPart.inOrder, id: \.self) { part in
                    SongPartRow(app: app, song: song.id, part: part, files: present)
                        .overlay(alignment: .bottom) {
                            // The next heading brings a line of its own.
                            if part != SongPart.inOrder.last {
                                HairlineView()
                            }
                        }
                        .contextMenu {
                            if part == .drums, present.drums != nil {
                                Button("Remove drum recording", systemImage: "minus.circle") {
                                    Task { await app.removeDrumRecording(of: song.id) }
                                }
                            }
                        }
                }
            }
        }
    }
}
