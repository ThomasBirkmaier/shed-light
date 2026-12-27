import PracticeCore
import SwiftUI

/// The songs of a performance in their order.
struct PlaylistScreen: View {
    /// The state of the app.
    let app: AppModel
    /// The playlist.
    let playlist: Gig

    /// Tells whether the drummer chooses songs.
    @State private var isChoosing: Bool = false

    /// The songs, albums and playlists.
    private var library: Library { app.shelf?.library ?? .empty }

    var body: some View {
        List {
            Group {
                NameField(prompt: "Name", name: playlist.name) { name in
                    app.changeLibrary { library in library.rename(gig: playlist.id, to: name) }
                }
                HStack(alignment: .firstTextBaseline) {
                    GroupHeading(title: "Songs")
                    Button("Add") { isChoosing = true }
                        .buttonStyle(PillButtonStyle(isFilled: false))
                }
            }
            .plainRow()
            songs
            Group {
                GroupLine()
                RemoveRow(title: "Delete playlist", consequence: "The songs stay in the library.") {
                    app.changeLibrary { library in library.remove(gig: playlist.id) }
                }
            }
            .plainRow()
        }
        .plainList()
        .navigationTitle("Edit playlist")
        .navigationBarTitleDisplayMode(.inline)
        // Everybody comes here to change something, so the songs can move at once.
        .environment(\.editMode, .constant(.active))
        .sheet(isPresented: $isChoosing) {
            SongChooser(library: library, chosen: playlist.songs, choose: setSongs)
        }
    }

    /// The songs, which the drummer can move and take out.
    private var songs: some View {
        ForEach(library.songs(playlist.songs)) { song in
            HStack(spacing: 0) {
                Text(song.title)
                    .textSize(Theme.TextSize.body)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button("Take out \(song.title)", systemImage: "xmark") {
                    setSongs(playlist.songs.filter { other in other != song.id })
                }
                .buttonStyle(IconButtonStyle(size: Theme.TextSize.choice, color: .mutedInk))
            }
        }
        .onMove { places, target in
            var changed: [LibrarySong.ID] = playlist.songs
            changed.move(fromOffsets: places, toOffset: target)
            setSongs(changed)
        }
        .plainRow()
    }

    /// Gives the playlist its songs.
    private func setSongs(_ songs: [LibrarySong.ID]) {
        app.changeLibrary { library in library.setSongs(songs, of: playlist.id) }
    }
}
