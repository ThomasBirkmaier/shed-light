import PracticeCore
import SwiftUI

/// Changes the title, the picture, the artist, the album, the playlists and the drum map of a song, or deletes it.
struct SongEditor: View {
    /// The state of the app.
    let app: AppModel
    /// The song.
    let song: LibrarySong

    /// The songs, albums and playlists.
    private var library: Library { app.shelf?.library ?? .empty }

    /// The album of the song, or nothing for a single.
    private var album: Binding<Album.ID?> {
        Binding {
            library.albums.first { album in album.songs.contains(song.id) }?.id
        } set: { album in
            app.changeLibrary { library in library.move(song.id, to: album, at: .max) }
        }
    }

    var body: some View {
        List {
            Section("Title") {
                NameField(prompt: "Title", name: song.title) { title in
                    app.changeLibrary { library in library.rename(song: song.id, to: title) }
                }
            }
            .listRowBackground(Color.panel)
            cover
            artist
            albums
            playlists
            Section("Drums") {
                NavigationLink("Drum map", value: LibraryPage.drumMap(song.id))
                    .frame(minHeight: Theme.touchSize)
                if app.hasDrumRecording(song.id) {
                    Button("Remove the drum recording", systemImage: "minus.circle") {
                        Task { await app.removeDrumRecording(of: song.id) }
                    }
                    .frame(minHeight: Theme.touchSize)
                }
            }
            .listRowBackground(Color.panel)
            Section {
                Button("Delete song", systemImage: "trash", role: .destructive) {
                    Task { await app.remove(song.id) }
                }
                .frame(minHeight: Theme.touchSize)
            }
            .listRowBackground(Color.panel)
        }
        .scrollContentBackground(.hidden)
        .background(.stage)
        .navigationTitle(song.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    /// The picture of the song.
    private var cover: some View {
        CoverSection(app: app, owner: .song(song.id), art: app.covers.art(of: song.id, in: library))
    }

    /// The artist of the song.
    private var artist: some View {
        ArtistSection(
            library: library,
            artist: library.artist(ofSong: song.id),
            allowsNone: library.album(of: song.id)?.artist == nil
        ) { artist in
            app.changeLibrary { library in
                library.setArtist(artist, ofSong: song.id)
                if let artist: String {
                    library.respell(artist)
                }
            }
        }
    }

    /// The album of the song.
    private var albums: some View {
        Section("Album") {
            Picker("Album", selection: album) {
                Text("None").tag(Album.ID?.none)
                ForEach(library.albums) { album in
                    Text(album.name).tag(Album.ID?.some(album.id))
                }
            }
            NewNameRow(title: "New album") { name in
                app.changeLibrary { library in
                    library.move(song.id, to: library.album(named: name), at: .max)
                }
            }
        }
        .listRowBackground(Color.panel)
    }

    /// The playlists that hold the song.
    private var playlists: some View {
        Section("Playlists") {
            ForEach(library.gigs) { playlist in
                Toggle(playlist.name, isOn: membership(in: playlist))
            }
            NewNameRow(title: "New playlist") { name in
                app.changeLibrary { library in library.setSongs([song.id], of: library.addGig(named: name)) }
            }
        }
        .tint(.mutedInk)
        .listRowBackground(Color.panel)
    }

    /// Tells whether a playlist holds the song, and puts it in or takes it out.
    private func membership(in playlist: Gig) -> Binding<Bool> {
        Binding {
            playlist.songs.contains(song.id)
        } set: { isIn in
            let others: [LibrarySong.ID] = playlist.songs.filter { other in other != song.id }
            app.changeLibrary { library in
                library.setSongs(isIn ? others + [song.id] : others, of: playlist.id)
            }
        }
    }
}
