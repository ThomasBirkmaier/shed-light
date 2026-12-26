import PracticeCore
import SwiftUI

/// The albums beside each other, which the drummer moves with a finger.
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
    /// The space in points between the content and the edge of the display, up to which the covers run.
    let margin: CGFloat
    /// Shows a page of the library.
    let open: (LibraryPage) -> Void

    /// The songs, albums and playlists.
    private var library: Library { app.shelf?.library ?? .empty }

    var body: some View {
        ScrollView(.horizontal) {
            LazyHStack(alignment: .top, spacing: Metrics.spacing) {
                ForEach(library.albums) { album in
                    Button {
                        open(.album(album.id))
                    } label: {
                        tile(for: album)
                    }
                    .buttonStyle(.plain)
                }
            }
            .scrollTargetLayout()
        }
        .scrollIndicators(.hidden)
        .scrollTargetBehavior(.viewAligned)
        .contentMargins(.horizontal, margin, for: .scrollContent)
        .padding(.horizontal, -margin)
        .fixedSize(horizontal: false, vertical: true)
    }

    /// The cover and the name of an album.
    private func tile(for album: Album) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            CoverView(
                art: app.covers.art(of: album.songs, in: library),
                side: Metrics.side,
                radius: Metrics.radius
            )
            .padding(.bottom, Metrics.textSpace)
            Text(album.name)
                .font(.system(size: Theme.TextSize.body, weight: .semibold))
            Text(album.songs.count.counting("song"))
                .font(.system(size: Theme.TextSize.detail))
                .foregroundStyle(.mutedInk)
        }
        .lineLimit(1)
        .frame(width: Metrics.side, alignment: .leading)
        .contentShape(.rect)
    }
}
