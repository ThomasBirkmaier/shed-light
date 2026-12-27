import PracticeCore
import SwiftUI

/// Changes the name, the picture and the artist of an album and the order of its songs.
struct AlbumScreen: View {
    /// The state of the app.
    let app: AppModel
    /// The album.
    let album: Album

    /// The songs, albums and playlists.
    private var library: Library { app.shelf?.library ?? .empty }

    /// The songs of the album.
    private var songs: [LibrarySong] { library.songs(album.songs) }

    var body: some View {
        List {
            Section {
                NameField(prompt: "Name", name: album.name) { name in
                    app.renameAlbum(album.id, to: name)
                }
            }
            .listRowBackground(Color.panel)
            cover
            artist
            Section("Songs") {
                ForEach(songs) { song in
                    Text(song.title)
                        .frame(minHeight: Theme.touchSize)
                }
                .onMove(perform: move)
                .listRowBackground(Color.panel)
            }
            Section {
                Button("Remove album", systemImage: "rectangle.stack.badge.minus", role: .destructive) {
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

    /// The picture of the album.
    private var cover: some View {
        CoverSection(app: app, owner: .album(album.id), art: app.covers.art(of: album, in: library))
    }

    /// The artist of the album.
    private var artist: some View {
        ArtistSection(
            library: library,
            artist: library.artist(ofAlbum: album.id),
            allowsNone: true
        ) { artist in
            app.changeLibrary { library in
                library.setArtist(artist, ofAlbum: album.id)
                if let artist: String {
                    library.respell(artist)
                }
            }
        }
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
