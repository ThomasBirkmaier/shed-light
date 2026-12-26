import PracticeCore
import SwiftUI

/// The songs of a performance in their order.
struct PlaylistScreen: View {
    /// The state of the app.
    let app: AppModel
    /// The playlist.
    let playlist: Gig

    /// Closes the screen.
    @Environment(\.dismiss)
    private var dismiss: DismissAction
    /// Tells whether the drummer chooses songs.
    @State private var isChoosing: Bool = false

    /// The songs, albums and playlists.
    private var library: Library { app.shelf?.library ?? .empty }

    var body: some View {
        List {
            Section {
                NameField(prompt: "Name", name: playlist.name) { name in
                    app.changeLibrary { library in library.rename(gig: playlist.id, to: name) }
                }
            }
            .listRowBackground(Color.panel)
            songs
            Section {
                Button("Delete playlist", systemImage: "trash", role: .destructive) {
                    dismiss()
                    app.changeLibrary { library in library.remove(gig: playlist.id) }
                }
                .frame(minHeight: Theme.touchSize)
            } footer: {
                Text("The songs stay in the library.")
            }
            .listRowBackground(Color.panel)
        }
        .scrollContentBackground(.hidden)
        .background(.stage)
        .navigationTitle(playlist.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { EditButton() }
        .sheet(isPresented: $isChoosing) {
            SongChooser(library: library, chosen: playlist.songs, choose: setSongs)
        }
    }

    /// The songs, which the drummer can move and take out.
    private var songs: some View {
        Section("Songs") {
            ForEach(library.songs(playlist.songs)) { song in
                SongRow(title: song.title, summary: song.summary, isOpen: app.settings.openSong == song.id) {
                    await app.open(song.id)
                }
            }
            .onMove { places, target in
                var changed: [LibrarySong.ID] = playlist.songs
                changed.move(fromOffsets: places, toOffset: target)
                setSongs(changed)
            }
            .onDelete { places in
                var changed: [LibrarySong.ID] = playlist.songs
                changed.remove(atOffsets: places)
                setSongs(changed)
            }
            Button("Choose songs", systemImage: "plus") { isChoosing = true }
                .frame(minHeight: Theme.touchSize)
                .listRowBackground(Color.panel)
        }
    }

    /// Gives the playlist its songs.
    private func setSongs(_ songs: [LibrarySong.ID]) {
        app.changeLibrary { library in library.setSongs(songs, of: playlist.id) }
    }
}
