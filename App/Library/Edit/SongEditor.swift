import PracticeCore
import SwiftUI

/// Changes the title, the files, the album and the playlists of a song.
struct SongEditor: View {
    /// The state of the app.
    let app: AppModel
    /// The song.
    let song: LibrarySong

    /// Closes the screen.
    @Environment(\.dismiss)
    private var dismiss: DismissAction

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

    /// Tells whether the screen for a new version of this song is open.
    private var isReplacing: Binding<Bool> {
        Binding {
            app.tray?.replacedSong?.id == song.id
        } set: { isOpen in
            if !isOpen {
                app.tray = nil
            }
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
            files
            albums
            playlists
            Section("Drums") {
                NavigationLink("Drum map", value: LibraryPage.drumMap(song.id))
                    .frame(minHeight: Theme.touchSize)
            }
            .listRowBackground(Color.panel)
            Section {
                Button("Delete song", systemImage: "trash", role: .destructive) {
                    dismiss()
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
        .navigationDestination(isPresented: isReplacing) {
            if let tray: ImportTray = app.tray {
                AddSongsScreen(app: app, tray: tray)
            }
        }
    }

    /// The way to a new version of the song.
    private var files: some View {
        Section {
            Button("Replace MIDI or audio", systemImage: "arrow.triangle.2.circlepath") {
                app.openTray(replacing: song.id)
            }
            .frame(minHeight: Theme.touchSize)
            if app.hasDrumRecording(song.id) {
                Button("Remove the drum recording", systemImage: "minus.circle") {
                    Task { await app.removeDrumRecording(of: song.id) }
                }
                .frame(minHeight: Theme.touchSize)
            }
        } header: {
            Text("Files")
        } footer: {
            Text("What you do not replace stays, and so do your loops, your sections and your settings.")
        }
        .listRowBackground(Color.panel)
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
        .tint(.success)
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
