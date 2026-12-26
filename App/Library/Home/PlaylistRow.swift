import PracticeCore
import SwiftUI

/// A playlist in the library.
struct PlaylistRow: View {
    /// The state of the app.
    let app: AppModel
    /// The playlist.
    let playlist: Gig
    /// Shows a page of the library.
    let open: (LibraryPage) -> Void

    /// The songs, albums and playlists.
    private var library: Library { app.shelf?.library ?? .empty }

    var body: some View {
        Button {
            open(.playlist(playlist.id))
        } label: {
            LibraryRow(
                title: playlist.name,
                detail: playlist.songs.count.counting("song"),
                isDetailUrgent: false,
                duration: library.duration(of: playlist.songs)
            ) {
                CoverStack(
                    arts: playlist.songs.map { song in app.covers.art(of: song, in: library) },
                    side: Theme.coverSide,
                    radius: Theme.coverRadius
                )
            }
        }
        .buttonStyle(.plain)
        .overlay(alignment: .bottom) { HairlineView() }
    }
}
