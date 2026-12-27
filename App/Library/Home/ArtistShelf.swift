import PracticeCore
import SwiftUI

/// The artists beside each other, each with a round cover of all songs.
struct ArtistShelf: View {
    /// The measures in points.
    private enum Metrics {
        static let side: CGFloat = 76
        static let radius: CGFloat = 38
        static let width: CGFloat = 92
        static let spacing: CGFloat = 12
        static let textSpace: CGFloat = 8
    }

    /// The state of the app.
    let app: AppModel
    /// The space in points between the content and the edge of the display, up to which the covers run.
    let margin: CGFloat
    /// Shows a page of the library.
    let open: (LibraryPage) -> Void

    /// The songs, albums and playlists.
    private var library: Library { app.shelf?.library ?? .empty }

    var body: some View {
        Shelf(margin: margin, spacing: Metrics.spacing) {
            ForEach(library.artistsByName, id: \.self) { artist in
                Button {
                    open(.artist(artist))
                } label: {
                    tile(for: artist)
                }
                .buttonStyle(.plain)
            }
        }
    }

    /// The cover and the name of an artist.
    private func tile(for artist: String) -> some View {
        VStack(spacing: Metrics.textSpace) {
            CoverView(
                art: app.covers.art(of: library.allSongs(of: artist), in: library),
                side: Metrics.side,
                radius: Metrics.radius
            )
            Text(artist)
                .font(.system(size: Theme.TextSize.detail, weight: .semibold))
                .lineLimit(1)
        }
        .frame(width: Metrics.width)
        .contentShape(.rect)
    }
}
