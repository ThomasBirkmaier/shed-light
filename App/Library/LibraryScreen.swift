import PracticeCore
import SwiftUI

/// The library with everything that it leads to.
struct LibraryScreen: View {
    /// What the covers depend on; the app also looks for changed files whenever the library opens.
    private struct CoverRequest: Hashable {
        let library: Library
        let isOpen: Bool
    }

    /// The state of the app.
    let app: AppModel

    /// The pages that lie over the first one.
    @State private var pages: [LibraryPage] = []

    /// The songs, albums and playlists.
    private var library: Library { app.shelf?.library ?? .empty }

    /// The open song, if the page leaves room for it.
    private var player: PracticeModel? {
        app.isLibraryOpen && app.tray == nil && pages.last?.isList ?? true ? app.practice : nil
    }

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
            LibraryHome(app: app, open: open)
                .navigationTitle("Library")
                .navigationDestination(for: LibraryPage.self, destination: page)
                .navigationDestination(isPresented: isAdding) {
                    if let tray: ImportTray = app.tray {
                        AddSongsScreen(app: app, tray: tray)
                    }
                }
        }
        .tint(.ink)
        .overlay {
            if let player: PracticeModel {
                MiniPlayer(app: app, practice: player)
                    .frame(maxHeight: .infinity, alignment: .bottom)
                    .ignoresSafeArea(.keyboard)
            }
        }
        .onChange(of: library) {
            pages.removeAll { page in !page.exists(in: library) }
        }
        .task(id: CoverRequest(library: library, isOpen: app.isLibraryOpen), priority: .utility) {
            if let shelf: SongShelf = app.shelf, app.isLibraryOpen || !app.covers.isComplete(for: library) {
                await app.covers.update(from: shelf)
            }
        }
    }

    /// Shows a page.
    private func open(_ page: LibraryPage) {
        pages.append(page)
    }

    /// Creates a page; it is empty while it goes away because its song, album or playlist is deleted.
    @ViewBuilder
    private func page(_ page: LibraryPage) -> some View {
        switch page {
        case .album(let id):
            library.album(id).map { album in SongListScreen(app: app, list: SongList(album), open: open) }

        case .albumEditor(let id):
            library.album(id).map { album in AlbumScreen(app: app, album: album) }

        case .drumMap(let id):
            DrumMapScreen(app: app, song: id.flatMap(library.song))

        case .folder:
            SongFolderScreen(app: app)

        case .licenses:
            LicensesScreen()

        case .playlist(let id):
            library.playlist(id).map { playlist in
                SongListScreen(app: app, list: SongList(playlist), open: open)
            }

        case .playlistEditor(let id):
            library.playlist(id).map { playlist in PlaylistScreen(app: app, playlist: playlist) }

        case .settings:
            SettingsScreen(app: app)

        case .song(let id):
            library.song(id).map { song in SongEditor(app: app, song: song) }

        case .sync:
            SyncScreen(app: app)
        }
    }
}
