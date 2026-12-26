import PracticeCore
import SwiftUI

/// Albums beside each other, each with its cover.
struct AlbumShelf: View {
    /// The measures in points.
    private enum Metrics {
        static let side: CGFloat = 140
        static let spacing: CGFloat = 16
        static let radius: CGFloat = 10
        static let textSpace: CGFloat = 8
    }

    /// The state of the app.
    let app: AppModel
    /// The albums.
    let albums: [Album]
    /// Tells whether the albums name their artists.
    let namesArtists: Bool
    /// The space in points between the content and the edge of the display, up to which the covers run.
    let margin: CGFloat
    /// Shows a page of the library.
    let open: (LibraryPage) -> Void

    /// The songs, albums and playlists.
    private var library: Library { app.shelf?.library ?? .empty }

    var body: some View {
        Shelf(margin: margin, spacing: Metrics.spacing) {
            ForEach(albums) { album in
                Button {
                    open(.album(album.id))
                } label: {
                    tile(for: album)
                }
                .buttonStyle(.plain)
            }
        }
    }

    /// The cover and the name of an album, with its artist or the number of its songs.
    private func tile(for album: Album) -> some View {
        let artist: String? = namesArtists ? library.knownArtist(library.artist(ofAlbum: album.id)) : nil
        return VStack(alignment: .leading, spacing: 0) {
            CoverView(
                art: app.covers.art(of: album.songs, in: library),
                side: Metrics.side,
                radius: Metrics.radius
            )
            .padding(.bottom, Metrics.textSpace)
            Text(album.name)
                .font(.system(size: Theme.TextSize.body, weight: .semibold))
            Text(artist ?? album.songs.count.counting("song"))
                .font(.system(size: Theme.TextSize.detail))
                .foregroundStyle(.mutedInk)
        }
        .lineLimit(1)
        .frame(width: Metrics.side, alignment: .leading)
        .contentShape(.rect)
    }
}
