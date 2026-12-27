import PracticeCore
import SongFolder
import SwiftUI

/// The library with everything that it leads to.
struct LibraryScreen: View {
    /// What the covers depend on; the app also looks for changed files whenever the library opens.
    private struct CoverRequest: Hashable {
        let library: Library
        let fileChanges: [LibrarySong.ID: Int]
        let isOpen: Bool
    }

    /// The state of the app.
    @Bindable var app: AppModel

    /// The songs, albums and playlists.
    private var library: Library { app.shelf?.library ?? .empty }

    /// The present state of what the covers depend on.
    private var coverRequest: CoverRequest {
        CoverRequest(library: library, fileChanges: app.shelf?.fileChanges ?? [:], isOpen: app.isLibraryOpen)
    }

    /// The open song, if the page leaves room for it.
    private var player: PracticeModel? {
        app.isLibraryVisible && app.libraryPages.last?.isList ?? true ? app.practice : nil
    }

    var body: some View {
        NavigationStack(path: $app.libraryPages) {
            LibraryHome(app: app, open: open)
                .navigationTitle("Library")
                .navigationDestination(for: LibraryPage.self, destination: page)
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
            app.libraryPages.removeAll { page in !page.exists(in: library) }
        }
        .task(id: coverRequest, priority: .utility) {
            if let shelf: SongShelf = app.shelf, app.isLibraryOpen || !app.covers.isComplete(for: library) {
                await app.covers.update(from: shelf)
            }
        }
    }

    /// Shows a page.
    private func open(_ page: LibraryPage) {
        app.libraryPages.append(page)
    }

    /// Creates a page; it is empty while it goes away because its song, album or playlist is deleted.
    @ViewBuilder
    private func page(_ page: LibraryPage) -> some View {
        switch page {
        case .album, .artist, .playlist:
            songs(on: page)

        case .albumEditor, .playlistEditor, .songEditor:
            editor(on: page)

        case .drumMap(let id):
            DrumMapScreen(app: app, song: id.flatMap(library.song))

        case .folder(let place):
            folderPage(about: place)

        case .licenses:
            LicensesScreen()

        case .newFiles:
            NewFilesPage(app: app)

        case .settings:
            SettingsScreen(app: app)

        case .song(let id):
            library.song(id).map { song in SongPage(app: app, song: song, open: open) }

        case .sync:
            SyncScreen(app: app)
        }
    }

    /// Creates a page that changes an album, a playlist or a song.
    @ViewBuilder
    private func editor(on page: LibraryPage) -> some View {
        switch page {
        case .albumEditor(let id):
            library.album(id).map { album in AlbumScreen(app: app, album: album) }

        case .playlistEditor(let id):
            library.playlist(id).map { playlist in PlaylistScreen(app: app, playlist: playlist) }

        case .songEditor(let id):
            library.song(id).map { song in SongEditor(app: app, song: song) }

        default:
            EmptyView()
        }
    }

    /// Creates the page about the folder in iCloud Drive, or about one of its files.
    @ViewBuilder
    private func folderPage(about place: FilePlace?) -> some View {
        if let place: FilePlace {
            UnplacedFileScreen(app: app, place: place)
        } else {
            SongFolderScreen(app: app)
        }
    }

    /// Creates a page that lists songs.
    @ViewBuilder
    private func songs(on page: LibraryPage) -> some View {
        switch page {
        case .album(let id):
            library.album(id).map { album in
                SongListScreen(app: app, list: SongList(album, in: library), open: open)
            }

        case .artist(let name):
            ArtistScreen(app: app, artist: library.knownArtist(name) ?? name, open: open)

        case .playlist(let id):
            library.playlist(id).map { playlist in
                SongListScreen(app: app, list: SongList(playlist), open: open)
            }

        default:
            EmptyView()
        }
    }
}
