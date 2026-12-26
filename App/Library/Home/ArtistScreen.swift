import PracticeCore
import SwiftUI

/// The albums and the other songs of an artist.
struct ArtistScreen: View {
    /// The measures of the page in points.
    private enum Metrics {
        static let titleTracking: CGFloat = -1
    }

    /// The state of the app.
    let app: AppModel
    /// The artist.
    let artist: String
    /// Shows a page of the library.
    let open: (LibraryPage) -> Void

    /// Tells whether the iPhone lies on its side.
    @Environment(\.verticalSizeClass)
    private var verticalSizeClass: UserInterfaceSizeClass?

    /// The songs, albums and playlists.
    private var library: Library { app.shelf?.library ?? .empty }

    var body: some View {
        let albums: [Album] = library.albums(of: artist)
        let singles: [LibrarySong] = library.singlesByTitle(of: artist)
        let isSplit: Bool = verticalSizeClass == .compact && !albums.isEmpty && !singles.isEmpty
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                head
                LibraryColumns(isSplit: isSplit) {
                    if !albums.isEmpty {
                        LibraryHeading(title: "Albums")
                        AlbumShelf(
                            app: app,
                            albums: albums,
                            namesArtists: false,
                            margin: isSplit ? 0 : Theme.screenMargin,
                            open: open
                        )
                    }
                } songs: {
                    if !singles.isEmpty {
                        LibraryHeading(title: albums.isEmpty ? "Songs" : "Other songs")
                        rows(for: singles)
                    }
                }
            }
            .padding(.horizontal, Theme.screenMargin)
        }
        .modifier(LibraryPageLook())
        .navigationTitle(artist)
        .navigationBarTitleDisplayMode(.inline)
        // The name stands large on the page already.
        .toolbar(removing: .title)
    }

    /// The name, and how much the library has of the artist.
    private var head: some View {
        VStack(alignment: .leading, spacing: Theme.smallSpacing) {
            Text(artist)
                .font(.system(size: Theme.TextSize.page, weight: .semibold))
                .tracking(Metrics.titleTracking)
                .accessibilityAddTraits(.isHeader)
            Text(library.extent(ofArtist: artist))
                .font(.system(size: Theme.TextSize.body))
                .foregroundStyle(.mutedInk)
        }
    }

    /// The lines of some songs.
    private func rows(for songs: [LibrarySong]) -> some View {
        LazyVStack(spacing: 0) {
            ForEach(songs) { song in
                SongRow(app: app, song: song, list: nil, number: nil, artist: artist, open: open)
            }
        }
    }
}
