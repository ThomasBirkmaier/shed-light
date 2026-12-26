import PracticeCore
import SwiftUI

/// The list of all playlists, albums and songs.
struct LibraryScreen: View {
    /// The state of the app.
    let app: AppModel

    /// The screens that lie over the list.
    @State private var pages: [LibraryPage] = []

    /// The songs, albums and performances.
    private var library: Library { app.shelf?.library ?? .empty }

    /// Tells whether the screen for new songs is open; that for a new version of a song belongs to this song.
    private var isAdding: Binding<Bool> {
        Binding {
            app.tray.map { tray in tray.replacedSong == nil } ?? false
        } set: { isOpen in
            if !isOpen {
                app.tray = nil
            }
        }
    }

    var body: some View {
        NavigationStack(path: $pages) {
            songs
                .scrollContentBackground(.hidden)
                .background(.stage)
                .navigationTitle("Songs")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close", systemImage: "xmark") { app.isLibraryOpen = false }
                    }
                    ToolbarItem(placement: .primaryAction) {
                        NavigationLink(value: LibraryPage.settings) {
                            Label("Settings", systemImage: "gearshape")
                        }
                    }
                    ToolbarItem(placement: .primaryAction) {
                        Button("Add songs", systemImage: "plus") { app.openTray(replacing: nil) }
                    }
                }
                .navigationDestination(for: LibraryPage.self, destination: page)
                .navigationDestination(isPresented: isAdding) {
                    if let tray: ImportTray = app.tray {
                        AddSongsScreen(app: app, tray: tray)
                    }
                }
        }
        .tint(.ink)
        .modifier(ProblemAlert(app: app, isCovered: false))
    }

    /// The songs, sorted by their albums.
    private var songs: some View {
        List {
            if library.songs.isEmpty {
                introduction
            } else if !library.gigs.isEmpty {
                playlists
            }
            ForEach(library.albums) { album in
                Section {
                    rows(library.songs(album.songs))
                } header: {
                    header(of: album)
                }
            }
            if !library.singles.isEmpty {
                Section(library.albums.isEmpty ? "" : "Songs") { rows(library.singles) }
            }
            if !library.songs.isEmpty, library.gigs.isEmpty {
                playlists
            }
            Section("To try the app") {
                SongRow(title: DemoSong.title, summary: nil, isOpen: app.settings.openSong == nil) {
                    await app.pick(nil)
                }
            }
        }
    }

    /// What the list says before the first song.
    private var introduction: some View {
        Section {
            VStack(alignment: .leading, spacing: Theme.margin) {
                Text("Practice your own songs")
                    .font(.system(size: Theme.TextSize.title, weight: .semibold))
                Text("A song needs its audio file and the MIDI file with your drums.")
                    .foregroundStyle(.mutedInk)
                MainButton(title: "Add a song") { app.openTray(replacing: nil) }
            }
            .padding(.vertical, Theme.spacing)
        }
        .listRowBackground(Color.panel)
    }

    /// The playlists for performances.
    private var playlists: some View {
        Section("Playlists") {
            ForEach(library.gigs) { playlist in
                NavigationLink(value: LibraryPage.playlist(playlist.id)) {
                    HStack {
                        Text(playlist.name)
                            .font(.system(size: Theme.TextSize.button, weight: .semibold))
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text(playlist.songs.count.counting("song"))
                            .foregroundStyle(.mutedInk)
                    }
                    .frame(minHeight: Theme.touchSize)
                }
            }
            NewNameRow(title: "New playlist") { name in
                app.changeLibrary { library in _ = library.addGig(named: name) }
            }
        }
        .listRowBackground(Color.panel)
    }

    /// The name of an album with the button that changes the album.
    private func header(of album: Album) -> some View {
        HStack {
            Text(album.name)
            Spacer()
            Button("Edit \(album.name)", systemImage: "ellipsis") {
                pages.append(.album(album.id))
            }
            .labelStyle(.iconOnly)
            .frame(width: Theme.touchSize, height: Theme.touchSize)
            .contentShape(.rect)
            .buttonStyle(.plain)
        }
    }

    /// The screen that a row leads to; it is empty after the song, the album or the playlist is deleted.
    @ViewBuilder
    private func page(_ page: LibraryPage) -> some View {
        switch page {
        case .album(let id):
            if let album: Album = library.albums.first(where: { album in album.id == id }) {
                AlbumScreen(app: app, album: album)
            }

        case .drumMap(let id):
            DrumMapScreen(app: app, song: id.flatMap(library.song))

        case .licenses:
            LicensesScreen()

        case .playlist(let id):
            if let playlist: Gig = library.gigs.first(where: { gig in gig.id == id }) {
                PlaylistScreen(app: app, playlist: playlist)
            }

        case .settings:
            SettingsScreen(app: app)

        case .song(let id):
            if let song: LibrarySong = library.song(id) {
                SongEditor(app: app, song: song)
            }

        case .sync:
            SyncScreen(app: app)
        }
    }

    /// The rows for some songs.
    private func rows(_ songs: [LibrarySong]) -> some View {
        ForEach(songs) { song in
            HStack(spacing: 0) {
                SongRow(title: song.title, summary: song.summary, isOpen: app.settings.openSong == song.id) {
                    await app.pick(song.id)
                }
                if app.openingSong == song.id {
                    ProgressView()
                }
                Button("Edit \(song.title)", systemImage: "ellipsis") {
                    pages.append(.song(song.id))
                }
                .labelStyle(.iconOnly)
                .foregroundStyle(.mutedInk)
                .frame(width: Theme.touchSize, height: Theme.touchSize)
                .contentShape(.rect)
                .buttonStyle(.plain)
            }
            .listRowBackground(Color.panel)
            .swipeActions {
                Button("Delete", systemImage: "trash", role: .destructive) {
                    Task { await app.remove(song.id) }
                }
            }
        }
    }
}
