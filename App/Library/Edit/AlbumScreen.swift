import PracticeCore
import SwiftUI

/// Changes the name of an album and the order of its songs.
struct AlbumScreen: View {
    /// The state of the app.
    let app: AppModel
    /// The album.
    let album: Album

    /// Closes the screen.
    @Environment(\.dismiss)
    private var dismiss: DismissAction

    /// The songs of the album.
    private var songs: [LibrarySong] { app.shelf?.library.songs(album.songs) ?? [] }

    var body: some View {
        List {
            Section {
                NameField(prompt: "Name", name: album.name) { name in
                    app.renameAlbum(album.id, to: name)
                }
            }
            .listRowBackground(Color.panel)
            Section("Songs") {
                ForEach(songs) { song in
                    let isOpen: Bool = app.settings.openSong == song.id
                    SongRow(title: song.title, summary: song.summary, isOpen: isOpen) {
                        await app.pick(song.id)
                    }
                }
                .onMove(perform: move)
            }
            Section {
                Button("Remove album", systemImage: "rectangle.stack.badge.minus", role: .destructive) {
                    dismiss()
                    app.changeLibrary { library in library.remove(album: album.id) }
                }
                .frame(minHeight: Theme.touchSize)
            } footer: {
                Text("The songs stay in the library.")
            }
            .listRowBackground(Color.panel)
        }
        .scrollContentBackground(.hidden)
        .background(.stage)
        .navigationTitle(album.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { EditButton() }
    }

    /// Moves songs to another place in the album.
    private func move(from places: IndexSet, to target: Int) {
        var changed: [LibrarySong.ID] = album.songs
        changed.move(fromOffsets: places, toOffset: target)
        app.changeLibrary { library in
            for song: LibrarySong.ID in changed {
                library.move(song, to: album.id, at: .max)
            }
        }
    }
}
