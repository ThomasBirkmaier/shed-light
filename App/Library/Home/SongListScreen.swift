import PracticeCore
import SwiftUI

/// The songs of an album or a playlist in their order.
struct SongListScreen: View {
    /// The measures of the page in points.
    private enum Metrics {
        static let coverSide: CGFloat = 190
        static let wideCoverSide: CGFloat = 120
        static let coverRadius: CGFloat = 10
        static let titleTracking: CGFloat = -1
        static let headSpace: CGFloat = 14
    }

    /// The state of the app.
    let app: AppModel
    /// The album or the playlist.
    let list: SongList
    /// Shows a page of the library.
    let open: (LibraryPage) -> Void

    /// Tells whether the iPhone lies on its side.
    @Environment(\.verticalSizeClass)
    private var verticalSizeClass: UserInterfaceSizeClass?

    /// The songs, albums and playlists.
    private var library: Library { app.shelf?.library ?? .empty }

    /// What the cover of the album shows, or that of a playlist without pictures: all songs, one after the other.
    private var art: CoverArt {
        if case .album(let id) = list.list, let album: Album = library.album(id) {
            app.covers.art(of: album, in: library)
        } else {
            app.covers.art(of: list.songs, in: library)
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                head
                    .padding(.bottom, Metrics.headSpace)
                RepeatControl(app: app, kind: list.kind, info: nil)
                LazyVStack(spacing: 0) {
                    ForEach(Array(library.songs(list.songs).enumerated()), id: \.element.id) { place, song in
                        SongRow(
                            app: app,
                            song: song,
                            list: list.list,
                            number: list.isNumbered ? place + 1 : nil,
                            artist: nil,
                            open: open
                        )
                    }
                }
                if list.songs.isEmpty {
                    invitation
                        .padding(.top, Theme.margin)
                }
            }
            .padding(.horizontal, Theme.screenMargin)
        }
        .modifier(LibraryPageLook())
        .navigationTitle(list.name)
        .navigationBarTitleDisplayMode(.inline)
        // The name stands large on the page already.
        .toolbar(removing: .title)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Edit") { open(list.editor) }
            }
        }
    }

    /// The way to the first songs of the list.
    @ViewBuilder private var invitation: some View {
        if list.isNumbered {
            Text("To add a song, tap Edit on its page and choose this album.")
                .font(.system(size: Theme.TextSize.body))
                .foregroundStyle(.mutedInk)
        } else {
            MainButton(title: "Choose songs") { open(list.editor) }
        }
    }

    /// The cover, the name and the length.
    @ViewBuilder private var head: some View {
        if verticalSizeClass == .compact {
            HStack(alignment: .bottom, spacing: Metrics.headSpace) {
                cover(side: Metrics.wideCoverSide)
                words
            }
        } else {
            VStack(alignment: .leading, spacing: Metrics.headSpace) {
                cover(side: Metrics.coverSide)
                words
            }
        }
    }

    /// The name, the artist and the length.
    private var words: some View {
        VStack(alignment: .leading, spacing: Theme.smallSpacing) {
            Text(list.name)
                .font(.system(size: Theme.TextSize.page, weight: .semibold))
                .tracking(Metrics.titleTracking)
                .accessibilityAddTraits(.isHeader)
            if let artist: String = list.artist {
                Text(artist)
                    .font(.system(size: Theme.TextSize.body, weight: .semibold))
            }
            Text(library.extent(of: list.songs))
                .font(.system(size: Theme.TextSize.body))
                .foregroundStyle(.mutedInk)
        }
    }

    /// The cover: the one of the album, or the pictures of the songs in a playlist if there are any.
    @ViewBuilder
    private func cover(side: CGFloat) -> some View {
        let arts: [CoverArt] = app.covers.arts(of: list.songs, in: library)
        if case .playlist = list.list, arts.contains(where: { art in art.picture != nil }) {
            CoverStack(arts: arts, side: side, radius: Metrics.coverRadius)
        } else {
            CoverView(art: art, side: side, radius: Metrics.coverRadius)
        }
    }
}
