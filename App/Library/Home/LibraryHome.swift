import PracticeCore
import SwiftUI

/// The first page of the library: the artists, the albums, the playlists and all songs at a glance.
struct LibraryHome: View {
    /// The measures of the page in points.
    private enum Metrics {
        static let headHeight: CGFloat = 52
        static let titleTracking: CGFloat = -1.3
        /// The space by which the last sign stands nearer to the edge than its touch area.
        static let toolShift: CGFloat = 12
    }

    /// The state of the app.
    let app: AppModel
    /// Shows a page of the library.
    let open: (LibraryPage) -> Void

    /// Tells whether the app asks for the name of a new playlist.
    @State private var isNaming: Bool = false
    /// Tells whether the iPhone lies on its side.
    @Environment(\.verticalSizeClass)
    private var verticalSizeClass: UserInterfaceSizeClass?

    /// The songs, albums and playlists.
    private var library: Library { app.shelf?.library ?? .empty }

    /// Tells whether the songs stand beside the artists, the albums and the playlists.
    private var hasColumns: Bool {
        verticalSizeClass == .compact
            && !(library.albums.isEmpty && library.gigs.isEmpty && !library.namesArtists)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                head
                if library.songs.isEmpty {
                    unplacedFiles
                    LibraryIntroduction(app: app)
                    lists
                } else {
                    LibraryColumns(isSplit: hasColumns) {
                        unplacedFiles
                        lists
                    } songs: {
                        songs
                    }
                }
            }
            .padding(.horizontal, Theme.screenMargin)
        }
        .modifier(LibraryPageLook())
        .toolbarVisibility(.hidden, for: .navigationBar)
        .modifier(
            NameQuestion(title: "New playlist", isAsking: $isNaming) { name in
                app.addPlaylist(named: name).map { playlist in open(.playlist(playlist)) }
            }
        )
    }

    /// The name of the page with the ways to new songs and to the settings.
    private var head: some View {
        HStack(spacing: 0) {
            Text("Library")
                .font(.system(size: Theme.TextSize.screen, weight: .semibold))
                .tracking(Metrics.titleTracking)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityAddTraits(.isHeader)
            Menu("Add", systemImage: "plus") {
                Button("Add songs", systemImage: "music.note") { app.openTray(replacing: nil) }
                Button("New playlist", systemImage: "music.note.list") { isNaming = true }
            }
            .menuStyle(.button)
            Button("Settings", systemImage: "slider.horizontal.3") { open(.settings) }
                .padding(.trailing, -Metrics.toolShift)
        }
        .buttonStyle(IconButtonStyle(size: Theme.TextSize.title, color: .ink))
        .frame(height: Metrics.headHeight)
    }

    /// The files in iCloud Drive that wait for their song.
    @ViewBuilder private var unplacedFiles: some View {
        if let keeper: FolderKeeper = app.keeper, !keeper.unplaced.isEmpty {
            UnplacedFiles(keeper: keeper, library: library, open: open)
        }
    }

    /// The artists, the albums and the playlists.
    @ViewBuilder private var lists: some View {
        let margin: CGFloat = hasColumns ? 0 : Theme.screenMargin
        if library.namesArtists {
            LibraryHeading(title: "Artists")
            ArtistShelf(app: app, margin: margin, open: open)
        }
        if !library.albums.isEmpty {
            LibraryHeading(title: "Albums")
            AlbumShelf(
                app: app,
                albums: library.albums,
                namesArtists: library.namesArtists,
                margin: margin,
                open: open
            )
        }
        if !library.gigs.isEmpty {
            LibraryHeading(title: "Playlists")
            ForEach(library.gigs) { playlist in
                PlaylistRow(app: app, playlist: playlist, open: open)
            }
        }
    }

    /// All songs.
    @ViewBuilder private var songs: some View {
        LibraryHeading(title: "Songs")
        LazyVStack(spacing: 0) {
            ForEach(library.songsByTitle) { song in
                SongRow(app: app, song: song, list: nil, number: nil, artist: nil, open: open)
            }
        }
    }
}
