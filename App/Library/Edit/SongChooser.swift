import PracticeCore
import SwiftUI

/// Chooses the songs of a playlist among all songs.
struct SongChooser: View {
    /// The songs, albums and playlists.
    let library: Library
    /// The songs of the playlist in their order.
    let chosen: [LibrarySong.ID]
    /// Takes the changed songs of the playlist.
    let choose: ([LibrarySong.ID]) -> Void

    /// Closes the screen.
    @Environment(\.dismiss)
    private var dismiss: DismissAction

    var body: some View {
        NavigationStack {
            List {
                ForEach(library.albums) { album in
                    Section(album.name) { rows(library.songs(album.songs)) }
                }
                if !library.singles.isEmpty {
                    Section("Songs") { rows(library.singles) }
                }
            }
            .scrollContentBackground(.hidden)
            .background(.stage)
            .navigationTitle("Choose songs")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", systemImage: "checkmark") { dismiss() }
                }
            }
        }
        .tint(.ink)
    }

    /// The rows for some songs; a tap puts a song at the end of the playlist or takes it out.
    private func rows(_ songs: [LibrarySong]) -> some View {
        ForEach(songs) { song in
            let isChosen: Bool = chosen.contains(song.id)
            Button {
                choose(isChosen ? chosen.filter { other in other != song.id } : chosen + [song.id])
            } label: {
                HStack {
                    Text(song.title)
                        .font(.system(size: Theme.TextSize.button, weight: .semibold))
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: isChosen ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(isChosen ? .success : .mutedInk)
                        .accessibilityHidden(true)
                }
                .frame(minHeight: Theme.touchSize)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(isChosen ? .isSelected : [])
        }
        .listRowBackground(Color.panel)
    }
}
