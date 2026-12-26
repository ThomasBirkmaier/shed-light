import PracticeCore
import SwiftUI

/// A song in a list: a tap opens it, and the button at its right leads to everything that the drummer can change in it.
struct SongRow: View {
    /// The space in points by which the sign of the button stands nearer to the edge than its touch area.
    private static let editShift: CGFloat = 12

    /// The state of the app.
    let app: AppModel
    /// The song.
    let song: LibrarySong
    /// The album or the playlist on whose page the song stands, or nothing.
    let list: OpenList?
    /// The number of the song on the page of its album, which takes the place of the cover, or nothing elsewhere.
    let number: Int?
    /// The artist that the page tells already, or nothing.
    let artist: String?
    /// Shows a page of the library.
    let open: (LibraryPage) -> Void

    /// The songs, albums and playlists.
    private var library: Library { app.shelf?.library ?? .empty }

    /// The words below the title: what the drummer has to do, or the artist and the album unless the page tells them.
    private var detail: String? {
        if song.summary.needsCheck {
            return "Check notes"
        }
        return number == nil ? library.origin(of: song.id, besides: artist) : library.guest(of: song.id)
    }

    var body: some View {
        HStack(spacing: 0) {
            Button {
                Task { await app.pick(song.id, from: list) }
            } label: {
                LibraryRow(
                    title: song.title,
                    detail: detail,
                    isDetailUrgent: song.summary.needsCheck,
                    duration: song.summary.duration
                ) { picture }
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(app.openSong == song.id ? .isSelected : [])
            Button("Files and notes of \(song.title)", systemImage: "ellipsis") { open(.song(song.id)) }
                .buttonStyle(IconButtonStyle(size: Theme.TextSize.button, color: .mutedInk))
                .padding(.trailing, -Self.editShift)
        }
        .overlay(alignment: .bottom) { HairlineView() }
        .contextMenu {
            Button("Edit", systemImage: "pencil") { open(.songEditor(song.id)) }
            Button("Delete", systemImage: "trash", role: .destructive) {
                Task { await app.remove(song.id) }
            }
        }
    }

    /// The cover or the number of the song, or the sign that the app is opening it.
    @ViewBuilder private var picture: some View {
        if app.openingSong == song.id {
            ProgressView()
        } else if let number: Int {
            Text(number, format: .number)
                .font(.system(size: Theme.TextSize.body))
                .monospacedDigit()
                .foregroundStyle(.mutedInk)
        } else {
            CoverView(
                art: app.covers.art(of: song.id, in: library),
                side: Theme.coverSide,
                radius: Theme.coverRadius
            )
        }
    }
}
