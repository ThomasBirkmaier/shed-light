import PracticeCore
import SwiftUI

/// Changes the title, the picture, the artist, the album, the playlists and the drum map of a song, or deletes it.
struct SongEditor: View {
    /// What goes with a song that the drummer deletes.
    static let removalConsequence: String = "This also deletes its loops and settings."

    /// The state of the app.
    let app: AppModel
    /// The song.
    let song: LibrarySong

    /// Tells whether the app asks for the name of a new album.
    @State private var isNamingAlbum: Bool = false
    /// Tells whether the app asks for the name of a new playlist.
    @State private var isNamingPlaylist: Bool = false
    /// Tells whether the song has a drum map of its own, which can change on the page of the map.
    @State private var hasOwnMap: Bool = false

    /// The songs, albums and playlists.
    private var library: Library { app.shelf?.library ?? .empty }

    /// The album of the song, or nothing for a single.
    private var album: Binding<Album.ID?> {
        Binding {
            library.album(of: song.id)?.id
        } set: { album in
            app.changeLibrary { library in library.move(song.id, to: album, at: .max) }
        }
    }

    /// The names of the playlists that hold the song.
    private var playlistNames: String {
        let names: [String] = library.gigs.filter { playlist in playlist.songs.contains(song.id) }.map(\.name)
        return names.isEmpty ? "None" : names.joined(separator: ", ")
    }

    var body: some View {
        PlainPage(title: "Edit song") {
            head
            artist
            albums
            playlists
            GroupLine()
            drums
            GroupLine()
            RemoveRow(title: "Delete song", consequence: Self.removalConsequence) {
                Task { await app.remove(song.id) }
            }
        }
        .onAppear { hasOwnMap = app.drumMap(of: song.id) != nil }
    }

    /// The cover and the title of the song.
    private var head: some View {
        EditorHead(
            app: app,
            owner: .song(song.id),
            art: app.covers.art(of: song.id, in: library),
            prompt: "Title",
            name: song.title
        ) { title in
            app.changeLibrary { library in library.rename(song: song.id, to: title) }
        }
    }

    /// The artist of the song.
    private var artist: some View {
        ArtistRow(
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
        MenuRow(name: "Album", value: library.album(of: song.id)?.name ?? "None") {
            Picker("Album", selection: album) {
                Text("None").tag(Album.ID?.none)
                ForEach(library.albums) { album in
                    Text(album.name).tag(Album.ID?.some(album.id))
                }
            }
            Button("New album", systemImage: "plus") { isNamingAlbum = true }
        }
        .modifier(
            NameQuestion(title: "New album", isAsking: $isNamingAlbum) { name in
                app.changeLibrary { library in
                    library.move(song.id, to: library.album(named: name), at: .max)
                }
            }
        )
    }

    /// The playlists that hold the song.
    private var playlists: some View {
        MenuRow(name: "Playlists", value: playlistNames) {
            ForEach(library.gigs) { playlist in
                Toggle(playlist.name, isOn: membership(in: playlist))
            }
            // A song often goes into more than one playlist.
            .menuActionDismissBehavior(.disabled)
            Button("New playlist", systemImage: "plus") { isNamingPlaylist = true }
        }
        .modifier(
            NameQuestion(title: "New playlist", isAsking: $isNamingPlaylist) { name in
                app.changeLibrary { library in library.setSongs([song.id], of: library.addGig(named: name)) }
            }
        )
    }

    /// The drum map of the song and the recording of its drums.
    @ViewBuilder private var drums: some View {
        NavigationLink(value: LibraryPage.drumMap(song.id)) {
            WayRow(
                title: "Drum map",
                detail: hasOwnMap ? "Own" : "Shared"
            )
        }
        .buttonStyle(.plain)
        if app.hasDrumRecording(song.id) {
            SettingRow(name: "Drum recording", info: nil) {
                Button("Remove") {
                    Task { await app.removeDrumRecording(of: song.id) }
                }
                .buttonStyle(PillButtonStyle(isFilled: false))
            }
        }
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
